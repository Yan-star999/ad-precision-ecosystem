package com.adcloud.platform.service;

import com.adcloud.platform.api.ApiSupport;
import com.adcloud.platform.db.Db;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * 广告创建、审核流转与投放商侧操作。
 */
public final class CampaignService {

    private static final BigDecimal MAX_BUDGET = new BigDecimal("100000000");
    private static final BigDecimal MAX_BID = new BigDecimal("100000");

    private CampaignService() {
    }

    public static String normalizeBillingModel(String value) throws ApiSupport.ApiException {
        String model = value == null ? "" : value.trim().toUpperCase(Locale.ROOT);
        if (!"CPM".equals(model) && !"CPC".equals(model)) {
            throw new ApiSupport.ApiException(400, "BAD_BILLING_MODEL", "计费模式仅支持 CPM 或 CPC");
        }
        return model;
    }

    public static BigDecimal validateMoney(BigDecimal value, String field, boolean bid) throws ApiSupport.ApiException {
        if (value == null || value.compareTo(BigDecimal.ZERO) <= 0) {
            throw new ApiSupport.ApiException(400, "BAD_AMOUNT", field + " 必须大于 0");
        }
        if (!bid && value.compareTo(MAX_BUDGET) > 0) {
            throw new ApiSupport.ApiException(400, "BAD_AMOUNT", "预算金额过大");
        }
        if (bid && value.compareTo(MAX_BID) > 0) {
            throw new ApiSupport.ApiException(400, "BAD_BID", "出价金额过大");
        }
        return value.setScale(4, RoundingMode.HALF_UP);
    }

    /**
     * 电商网站以会员身份提交广告，平台根据 member + merchant 找到归属的广告投放商账号。
     */
    public static long submitFromEcommerce(Map<String, Object> member, long merchantId, String campaignName,
                                           String productId, String productName, String category,
                                           String title, String subtitle, String imageUrl, String landingUrl,
                                           BigDecimal budgetTotal, String billingModel, BigDecimal bidAmount)
            throws ApiSupport.ApiException {
        if (!"ECOMMERCE".equals(member.get("type"))) {
            throw new ApiSupport.ApiException(403, "MEMBER_TYPE_FORBIDDEN", "仅电商会员可以提交广告");
        }
        if (merchantId <= 0) {
            throw new ApiSupport.ApiException(400, "BAD_MERCHANT", "缺少商家标识");
        }
        Map<String, Object> advertiser = Db.queryOne(
                "SELECT * FROM platform_user WHERE member_id = ? AND merchant_id = ? AND role = 'ADVERTISER' " +
                        "AND status = 'ACTIVE' ORDER BY id ASC LIMIT 1", member.get("id"), merchantId);
        if (advertiser == null) {
            throw new ApiSupport.ApiException(404, "ADVERTISER_NOT_FOUND",
                    "平台未找到商家 " + merchantId + " 的投放商账号，请先由管理员在平台创建");
        }
        return create(sanitizeName(campaignName), productId, productName, category, title, subtitle, imageUrl,
                landingUrl, budgetTotal, billingModel, bidAmount, ((Number) advertiser.get("id")).longValue(),
                ((Number) member.get("id")).longValue(), merchantId, "ECOMMERCE");
    }

    public static long createFromAdvertiser(Map<String, Object> user, String campaignName, String productId,
                                            String productName, String category, String title, String subtitle,
                                            String imageUrl, String landingUrl, BigDecimal budgetTotal,
                                            String billingModel, BigDecimal bidAmount) throws ApiSupport.ApiException {
        if (!"ADVERTISER".equals(user.get("role"))) {
            throw new ApiSupport.ApiException(403, "ROLE_FORBIDDEN", "仅广告投放商可以创建广告");
        }
        return create(sanitizeName(campaignName), productId, productName, category, title, subtitle, imageUrl,
                landingUrl, budgetTotal, billingModel, bidAmount, ((Number) user.get("id")).longValue(),
                ((Number) user.get("member_id")).longValue(), ((Number) user.get("merchant_id")).longValue(),
                "PLATFORM");
    }

    private static long create(String campaignName, String productId, String productName, String category,
                               String title, String subtitle, String imageUrl, String landingUrl,
                               BigDecimal budgetTotal, String billingModel, BigDecimal bidAmount, long advertiserId,
                               long memberId, long merchantId, String source) throws ApiSupport.ApiException {
        String model = normalizeBillingModel(billingModel);
        BigDecimal budget = validateMoney(budgetTotal, "预算", false);
        BigDecimal bid = validateMoney(bidAmount, "出价", true);
        if (campaignName.isEmpty() || campaignName.length() > 120) {
            throw new ApiSupport.ApiException(400, "BAD_CAMPAIGN_NAME", "广告名称不能为空且不超过 120 字");
        }
        title = trim(title);
        subtitle = trim(subtitle);
        if (title.isEmpty() || title.length() > 120) {
            throw new ApiSupport.ApiException(400, "BAD_CREATIVE_TITLE", "广告标题不能为空且不超过 120 字");
        }
        if (subtitle.length() > 255) {
            throw new ApiSupport.ApiException(400, "BAD_CREATIVE_SUBTITLE", "广告副标题不能超过 255 字");
        }
        if (landingUrl == null || !ApiSupport.isHttpUrlOrPath(landingUrl)) {
            throw new ApiSupport.ApiException(400, "BAD_LANDING_URL", "落地页地址不合法");
        }
        if (imageUrl != null && !imageUrl.isEmpty() && !ApiSupport.isHttpUrlOrPath(imageUrl)) {
            throw new ApiSupport.ApiException(400, "BAD_IMAGE_URL", "素材图片地址不合法");
        }
        if (productId == null || productId.isEmpty() || productId.length() > 64) {
            throw new ApiSupport.ApiException(400, "BAD_PRODUCT", "商品标识不合法");
        }
        if (productName == null || productName.isEmpty() || productName.length() > 200) {
            throw new ApiSupport.ApiException(400, "BAD_PRODUCT", "商品名称不合法");
        }
        if (category == null || category.isEmpty() || category.length() > 50) {
            throw new ApiSupport.ApiException(400, "BAD_CATEGORY", "商品分类不合法");
        }
        LocalDateTime now = LocalDateTime.now();
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                long campaignId;
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO ad_campaign (member_id, merchant_id, advertiser_id, source, name, product_id, " +
                                "product_name, category, budget_total, budget_spent, billing_model, bid_amount, status, " +
                                "submitted_at, created_at, updated_at) VALUES (?,?,?,?,?,?,?,?,?,0,?,?,'PENDING',?,?,?)",
                        PreparedStatement.RETURN_GENERATED_KEYS)) {
                    ps.setLong(1, memberId);
                    ps.setLong(2, merchantId);
                    ps.setLong(3, advertiserId);
                    ps.setString(4, source);
                    ps.setString(5, campaignName);
                    ps.setString(6, productId);
                    ps.setString(7, productName);
                    ps.setString(8, category);
                    ps.setBigDecimal(9, budget);
                    ps.setString(10, model);
                    ps.setBigDecimal(11, bid);
                    ps.setObject(12, now);
                    ps.setObject(13, now);
                    ps.setObject(14, now);
                    ps.executeUpdate();
                    try (java.sql.ResultSet rs = ps.getGeneratedKeys()) {
                        rs.next();
                        campaignId = rs.getLong(1);
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO ad_creative (campaign_id, title, subtitle, image_url, landing_url, created_at, updated_at) " +
                                "VALUES (?,?,?,?,?,?,?)")) {
                    ps.setLong(1, campaignId);
                    ps.setString(2, title);
                    ps.setString(3, subtitle);
                    ps.setString(4, imageUrl == null ? "" : imageUrl);
                    ps.setString(5, landingUrl);
                    ps.setObject(6, now);
                    ps.setObject(7, now);
                    ps.executeUpdate();
                }
                conn.commit();
                return campaignId;
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new Db.DataAccessException("创建广告失败: " + e.getMessage(), e);
        }
    }

    public static List<Map<String, Object>> statusForMerchant(long ecommerceMemberId, long merchantId, List<Long> ids) {
        List<Map<String, Object>> result = new ArrayList<>();
        if (ids == null || ids.isEmpty()) {
            return result;
        }
        StringBuilder placeholders = new StringBuilder();
        List<Object> params = new ArrayList<>();
        params.add(ecommerceMemberId);
        params.add(merchantId);
        for (Long id : ids) {
            if (id == null || id <= 0) {
                continue;
            }
            if (placeholders.length() > 0) {
                placeholders.append(",");
            }
            placeholders.append("?");
            params.add(id);
        }
        if (placeholders.length() == 0) {
            return result;
        }
        List<Map<String, Object>> rows = Db.query(
                "SELECT id, status, audit_remark, budget_total, budget_spent, updated_at FROM ad_campaign " +
                        "WHERE member_id = ? AND merchant_id = ? AND id IN (" + placeholders + ") ORDER BY id",
                params.toArray());
        for (Map<String, Object> row : rows) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("campaignId", row.get("id"));
            item.put("status", row.get("status"));
            item.put("auditRemark", row.get("audit_remark"));
            item.put("budgetTotal", row.get("budget_total"));
            item.put("budgetSpent", row.get("budget_spent"));
            item.put("updatedAt", com.adcloud.platform.util.Fmt.dateTime(row.get("updated_at")));
            result.add(item);
        }
        return result;
    }

    public static void resubmit(long campaignId, long advertiserId, long merchantId, String title, String subtitle,
                                String imageUrl, String landingUrl, BigDecimal budgetTotal, String billingModel,
                                BigDecimal bidAmount) throws ApiSupport.ApiException {
        String model = normalizeBillingModel(billingModel);
        BigDecimal budget = validateMoney(budgetTotal, "预算", false);
        BigDecimal bid = validateMoney(bidAmount, "出价", true);
        if (title == null || title.trim().isEmpty() || title.trim().length() > 120) {
            throw new ApiSupport.ApiException(400, "BAD_CREATIVE_TITLE", "广告标题不能为空且不超过 120 字");
        }
        if (subtitle != null && subtitle.length() > 255) {
            throw new ApiSupport.ApiException(400, "BAD_CREATIVE_SUBTITLE", "广告副标题不能超过 255 字");
        }
        if (landingUrl == null || !com.adcloud.platform.api.ApiSupport.isHttpUrlOrPath(landingUrl)) {
            throw new ApiSupport.ApiException(400, "BAD_LANDING_URL", "落地页地址不合法");
        }
        if (imageUrl != null && !imageUrl.isEmpty() && !com.adcloud.platform.api.ApiSupport.isHttpUrlOrPath(imageUrl)) {
            throw new ApiSupport.ApiException(400, "BAD_IMAGE_URL", "素材图片地址不合法");
        }
        LocalDateTime now = LocalDateTime.now();
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                int updated;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT id FROM ad_campaign WHERE id=? AND advertiser_id=? AND merchant_id=? AND status='REJECTED' FOR UPDATE")) {
                    ps.setLong(1, campaignId);
                    ps.setLong(2, advertiserId);
                    ps.setLong(3, merchantId);
                    try (java.sql.ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) {
                            throw new ApiSupport.ApiException(409, "RESUBMIT_NOT_ALLOWED", "仅被驳回的广告可以重新提交");
                        }
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE ad_campaign SET status='PENDING', audit_remark=NULL, reviewed_by=NULL, reviewed_at=NULL, " +
                                "billing_model=?, bid_amount=?, budget_total=?, submitted_at=?, updated_at=? WHERE id=?")) {
                    ps.setString(1, model);
                    ps.setBigDecimal(2, bid);
                    ps.setBigDecimal(3, budget);
                    ps.setObject(4, now);
                    ps.setObject(5, now);
                    ps.setLong(6, campaignId);
                    updated = ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE ad_creative SET title=?, subtitle=?, image_url=?, landing_url=?, updated_at=? WHERE campaign_id=?")) {
                    ps.setString(1, title.trim());
                    ps.setString(2, subtitle == null ? "" : subtitle.trim());
                    ps.setString(3, imageUrl == null ? "" : imageUrl);
                    ps.setString(4, landingUrl);
                    ps.setObject(5, now);
                    ps.setLong(6, campaignId);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO campaign_audit (campaign_id, admin_id, action, remark, created_at) VALUES (?,NULL,'RESUBMITTED',?,NOW())")) {
                    ps.setLong(1, campaignId);
                    ps.setString(2, "投放商修改素材后重新提交审核");
                    ps.executeUpdate();
                }
                conn.commit();
            } catch (ApiSupport.ApiException e) {
                conn.rollback();
                throw e;
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new Db.DataAccessException("重新提交失败: " + e.getMessage(), e);
        }
    }

    private static String sanitizeName(String name) {
        return trim(name);
    }

    private static String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
