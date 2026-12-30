package com.adcloud.platform.service;

import com.adcloud.platform.api.ApiSupport;
import com.adcloud.platform.db.Db;
import com.google.gson.Gson;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * 精准广告召回：只返回与访客兴趣档案匹配、且处于在投状态并有可用预算的广告。
 */
public final class AdServeService {

    private static final Gson GSON = new Gson();

    private AdServeService() {
    }

    public static Map<String, Object> serve(Map<String, Object> mediaMember, String userKey, String slotCode,
                                           int requestedCount, String context, String ip, String userAgent)
            throws ApiSupport.ApiException {
        Map<String, Object> slot = Db.queryOne("SELECT * FROM ad_slot WHERE member_id = ? AND slot_code = ?",
                mediaMember.get("id"), slotCode);
        if (slot == null) {
            throw new ApiSupport.ApiException(404, "SLOT_NOT_FOUND", "广告位不存在或不属于当前媒体");
        }
        if (!"ENABLED".equals(slot.get("status"))) {
            throw new ApiSupport.ApiException(409, "SLOT_DISABLED", "广告位已停用");
        }
        int count = Math.max(1, Math.min(3, requestedCount));
        List<Map<String, Object>> interestRows = InterestService.topInterests(userKey, 20);
        List<Map<String, Object>> topInterests = new ArrayList<>();
        for (Map<String, Object> interest : interestRows) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("category", interest.get("category"));
            item.put("weight", interest.get("weight"));
            topInterests.add(item);
        }

        List<Map<String, Object>> candidates = Db.query(
                "SELECT c.id, c.name, c.product_name, c.category, c.budget_total, c.budget_spent, c.billing_model, " +
                        "c.bid_amount, c.status AS campaign_status, cr.title, cr.subtitle, cr.image_url, cr.landing_url, " +
                        "u.display_name AS advertiser_name, u.merchant_name, u.status AS advertiser_status, " +
                        "i.weight AS interest_weight " +
                        "FROM ad_campaign c " +
                        "JOIN ad_creative cr ON cr.campaign_id = c.id " +
                        "JOIN platform_user u ON u.id = c.advertiser_id " +
                        "JOIN member m ON m.id = c.member_id AND m.type = 'ECOMMERCE' AND m.status = 'ACTIVE' " +
                        "JOIN user_interest i ON i.user_key = ? AND i.category = c.category AND i.weight > 0 " +
                        "WHERE c.status = 'ACTIVE' AND c.budget_spent < c.budget_total " +
                        "AND u.status = 'ACTIVE' AND c.merchant_id = u.merchant_id " +
                        "ORDER BY i.weight DESC, (c.last_served_at IS NULL) DESC, " +
                        "CASE WHEN c.last_served_at IS NULL THEN c.id END DESC, " +
                        "c.last_served_at ASC, c.id ASC LIMIT 100", userKey);

        List<Map<String, Object>> ads = new ArrayList<>();
        List<Long> servedIds = new ArrayList<>();
        for (Map<String, Object> c : candidates) {
            if (ads.size() >= count) {
                break;
            }
            BigDecimal total = (BigDecimal) c.get("budget_total");
            BigDecimal spent = (BigDecimal) c.get("budget_spent");
            BigDecimal bid = (BigDecimal) c.get("bid_amount");
            if (total == null || spent == null || bid == null) {
                continue;
            }
            BigDecimal remaining = total.subtract(spent);
            BigDecimal minCharge = "CPM".equals(c.get("billing_model"))
                    ? bid.divide(new BigDecimal("1000"), 4, RoundingMode.HALF_UP)
                    : bid;
            if (remaining.compareTo(minCharge) < 0) {
                continue;
            }
            Map<String, Object> ad = new LinkedHashMap<>();
            ad.put("campaignId", c.get("id"));
            ad.put("campaignName", c.get("name"));
            ad.put("advertiserName", c.get("advertiser_name"));
            ad.put("merchantName", c.get("merchant_name"));
            ad.put("title", c.get("title"));
            ad.put("subtitle", c.get("subtitle"));
            ad.put("imageUrl", c.get("image_url"));
            ad.put("landingUrl", c.get("landing_url"));
            ad.put("productName", c.get("product_name"));
            ad.put("category", c.get("category"));
            ad.put("billingModel", c.get("billing_model"));
            ad.put("interestWeight", c.get("interest_weight"));
            ads.add(ad);
            servedIds.add(((Number) c.get("id")).longValue());
        }

        String requestId = UUID.randomUUID().toString();
        LocalDateTime now = LocalDateTime.now();
        Db.update("INSERT INTO ad_request (request_id, member_id, slot_id, user_key, served_campaign_ids, profile_snapshot, " +
                        "context, ip, user_agent, created_at) VALUES (?,?,?,?,?,?,?,?,?,?)",
                requestId, mediaMember.get("id"), slot.get("id"), userKey, GSON.toJson(servedIds),
                InterestService.profileSnapshot(userKey), truncate(context, 200), truncate(ip, 64),
                truncate(userAgent, 255), now);
        // 记录最近一次被召回/展示的时间，实现在投广告之间的轮换，避免新广告被老广告长期压制。
        for (Long id : servedIds) {
            Db.update("UPDATE ad_campaign SET last_served_at = NOW(6) WHERE id = ?", id);
        }

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("requestId", requestId);
        data.put("slotCode", slotCode);
        data.put("userKey", userKey);
        data.put("topInterests", topInterests);
        data.put("ads", ads);
        data.put("requestedCount", count);
        data.put("matchedCount", ads.size());
        return data;
    }

    private static String truncate(String value, int max) {
        if (value == null) {
            return "";
        }
        String s = value.trim();
        return s.length() <= max ? s : s.substring(0, max);
    }
}
