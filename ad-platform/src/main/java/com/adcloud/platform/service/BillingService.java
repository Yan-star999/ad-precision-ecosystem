package com.adcloud.platform.service;

import com.adcloud.platform.api.ApiSupport;
import com.adcloud.platform.db.Db;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonParser;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * 媒体曝光/点击回传与费用结算。
 * - CPM 广告：每次曝光计费 bid / 1000，点击免费；
 * - CPC 广告：每次点击计费 bid，曝光免费；
 * - 每次行为都会生成一条 billing_record（免费行为金额为 0），结算单按媒体、按事件统计曝光与点击。
 * - 广告主预算不足时按剩余预算封顶，预算耗尽后广告自动 COMPLETED。
 */
public final class BillingService {

    private BillingService() {
    }

    public static Map<String, Object> reportEvent(Map<String, Object> mediaMember, String eventType, String requestId,
                                                 long campaignId, String eventId, long occurredAtMillis)
            throws Exception {
        boolean isClick = "CLICK".equals(eventType);
        LocalDateTime eventTime = LocalDateTime.now();
        if (occurredAtMillis > 0) {
            eventTime = Instant.ofEpochMilli(occurredAtMillis).atZone(ZoneId.systemDefault()).toLocalDateTime();
        }
        LocalDateTime now = LocalDateTime.now();
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                Map<String, Object> adRequest = null;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT * FROM ad_request WHERE request_id = ? AND member_id = ?")) {
                    ps.setString(1, requestId);
                    ps.setLong(2, ((Number) mediaMember.get("id")).longValue());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            adRequest = mapRow(rs);
                        }
                    }
                }
                if (adRequest == null) {
                    throw new ApiSupport.ApiException(404, "REQUEST_NOT_FOUND", "广告请求不存在或不属于当前媒体");
                }
                if (!served(adRequest.get("served_campaign_ids"), campaignId)) {
                    throw new ApiSupport.ApiException(403, "CAMPAIGN_NOT_SERVED", "该广告未出现在此次广告请求中");
                }

                // 锁定活动，串行化同一活动的计费与预算扣减。
                Map<String, Object> campaign = null;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT c.*, cr.landing_url FROM ad_campaign c JOIN ad_creative cr ON cr.campaign_id=c.id " +
                                "WHERE c.id = ? FOR UPDATE")) {
                    ps.setLong(1, campaignId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            campaign = mapRow(rs);
                        }
                    }
                }
                if (campaign == null) {
                    throw new ApiSupport.ApiException(404, "CAMPAIGN_NOT_FOUND", "广告不存在");
                }

                String existingTable = isClick ? "ad_click" : "ad_impression";
                try (PreparedStatement ps = conn.prepareStatement("SELECT id FROM " + existingTable + " WHERE event_id = ?")) {
                    ps.setString(1, eventId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            conn.commit();
                            return result(true, BigDecimal.ZERO, campaign, true);
                        }
                    }
                }

                String table = existingTable;
                String sql = isClick
                        ? "INSERT INTO ad_click (event_id, request_id, campaign_id, slot_id, member_id, user_key, event_time, created_at) " +
                        "VALUES (?,?,?,?,?,?,?,?)"
                        : "INSERT INTO ad_impression (event_id, request_id, campaign_id, slot_id, member_id, user_key, event_time, created_at) " +
                        "VALUES (?,?,?,?,?,?,?,?)";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, eventId);
                    ps.setString(2, requestId);
                    ps.setLong(3, campaignId);
                    ps.setLong(4, ((Number) adRequest.get("slot_id")).longValue());
                    ps.setLong(5, ((Number) mediaMember.get("id")).longValue());
                    ps.setString(6, (String) adRequest.get("user_key"));
                    ps.setObject(7, eventTime);
                    ps.setObject(8, now);
                    ps.executeUpdate();
                }

                BigDecimal bid = (BigDecimal) campaign.get("bid_amount");
                String model = String.valueOf(campaign.get("billing_model"));
                BigDecimal cost = BigDecimal.ZERO.setScale(4, RoundingMode.HALF_UP);
                if (isClick && "CPC".equals(model)) {
                    cost = bid.setScale(4, RoundingMode.HALF_UP);
                } else if (!isClick && "CPM".equals(model)) {
                    cost = bid.divide(new BigDecimal("1000"), 4, RoundingMode.HALF_UP);
                }
                BigDecimal budgetTotal = (BigDecimal) campaign.get("budget_total");
                BigDecimal spent = (BigDecimal) campaign.get("budget_spent");
                BigDecimal remaining = budgetTotal.subtract(spent).max(BigDecimal.ZERO);
                BigDecimal billedCost = cost.min(remaining).setScale(4, RoundingMode.HALF_UP);
                BigDecimal newSpent = spent.add(billedCost);
                boolean exhausted = newSpent.compareTo(budgetTotal) >= 0;

                BigDecimal revenueShare = (BigDecimal) mediaMember.get("revenue_share");
                if (revenueShare == null) {
                    revenueShare = new BigDecimal("0.8000");
                }
                BigDecimal mediaIncome = billedCost.multiply(revenueShare).setScale(4, RoundingMode.HALF_UP);
                BigDecimal platformFee = billedCost.subtract(mediaIncome).setScale(4, RoundingMode.HALF_UP);

                if (exhausted) {
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE ad_campaign SET budget_spent = ?, status = 'COMPLETED', completed_at = ?, updated_at = ? WHERE id = ?")) {
                        ps.setBigDecimal(1, newSpent);
                        ps.setObject(2, now);
                        ps.setObject(3, now);
                        ps.setLong(4, campaignId);
                        ps.executeUpdate();
                    }
                } else {
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE ad_campaign SET budget_spent = ?, updated_at = ? WHERE id = ?")) {
                        ps.setBigDecimal(1, newSpent);
                        ps.setObject(2, now);
                        ps.setLong(3, campaignId);
                        ps.executeUpdate();
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO billing_record (event_type, event_id, campaign_id, member_id, slot_id, cost, " +
                                "media_income, platform_fee, settlement_id, event_time, created_at) VALUES (?,?,?,?,?,?,?,?,NULL,?,?)")) {
                    ps.setString(1, isClick ? "CLICK" : "IMPRESSION");
                    ps.setString(2, eventId);
                    ps.setLong(3, campaignId);
                    ps.setLong(4, ((Number) mediaMember.get("id")).longValue());
                    ps.setLong(5, ((Number) adRequest.get("slot_id")).longValue());
                    ps.setBigDecimal(6, billedCost);
                    ps.setBigDecimal(7, mediaIncome);
                    ps.setBigDecimal(8, platformFee);
                    ps.setObject(9, eventTime);
                    ps.setObject(10, now);
                    ps.executeUpdate();
                }
                conn.commit();
                Map<String, Object> data = result(false, billedCost, campaign, exhausted);
                data.put("mediaIncome", mediaIncome);
                data.put("platformFee", platformFee);
                data.put("budgetExhausted", exhausted);
                return data;
            } catch (ApiSupport.ApiException e) {
                conn.rollback();
                throw e;
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new Db.DataAccessException("回传结算失败: " + e.getMessage(), e);
        }
    }

    private static Map<String, Object> result(boolean duplicate, BigDecimal cost, Map<String, Object> campaign,
                                              boolean exhausted) {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("accepted", true);
        data.put("duplicate", duplicate);
        data.put("cost", cost);
        data.put("billingModel", campaign.get("billing_model"));
        data.put("landingUrl", campaign.get("landing_url"));
        data.put("campaignStatus", exhausted ? "COMPLETED" : campaign.get("status"));
        return data;
    }

    private static boolean served(Object servedJson, long campaignId) {
        if (servedJson == null) {
            return false;
        }
        try {
            JsonElement el = new JsonParser().parse(String.valueOf(servedJson));
            if (!el.isJsonArray()) {
                return false;
            }
            JsonArray arr = el.getAsJsonArray();
            for (JsonElement item : arr) {
                if (item.getAsLong() == campaignId) {
                    return true;
                }
            }
        } catch (Exception e) {
            return false;
        }
        return false;
    }

    private static Map<String, Object> mapRow(ResultSet rs) throws SQLException {
        Map<String, Object> row = new LinkedHashMap<>();
        java.sql.ResultSetMetaData meta = rs.getMetaData();
        for (int i = 1; i <= meta.getColumnCount(); i++) {
            row.put(meta.getColumnLabel(i).toLowerCase(java.util.Locale.ROOT), rs.getObject(i));
        }
        return row;
    }
}
