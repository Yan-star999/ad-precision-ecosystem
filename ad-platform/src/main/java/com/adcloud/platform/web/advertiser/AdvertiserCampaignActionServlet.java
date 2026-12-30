package com.adcloud.platform.web.advertiser;

import com.adcloud.platform.api.ApiSupport;
import com.adcloud.platform.db.Db;
import com.adcloud.platform.service.CampaignService;
import com.adcloud.platform.util.Web;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.LocalDateTime;
import java.util.Map;

/**
 * 投放商操作：启动 / 暂停 / 追加预算 / 驳回后修改重提。
 */
@WebServlet("/advertiser/campaign/action")
public class AdvertiserCampaignActionServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        long merchantId = ((Number) user.get("merchant_id")).longValue();
        long campaignId = Web.longParam(request, "campaignId", 0L);
        String action = Web.param(request, "action");
        String back = request.getContextPath() + "/advertiser/campaign?id=" + campaignId;

        if (campaignId <= 0) {
            Web.flash(request, "error", "广告不存在");
            response.sendRedirect(request.getContextPath() + "/advertiser/campaigns");
            return;
        }
        try {
            switch (action) {
                case "start" -> start(request, campaignId, memberId, merchantId);
                case "pause" -> pause(request, campaignId, memberId, merchantId);
                case "budget" -> addBudget(request, campaignId, memberId, merchantId);
                case "resubmit" -> {
                    CampaignService.resubmit(campaignId, ((Number) user.get("id")).longValue(), merchantId,
                            Web.param(request, "title"), Web.param(request, "subtitle"),
                            Web.param(request, "imageUrl"), Web.param(request, "landingUrl"),
                            Web.decimalParam(request, "budgetTotal"), Web.param(request, "billingModel"),
                            Web.decimalParam(request, "bidAmount"));
                    Web.flash(request, "success", "已修改素材并重新提交审核");
                }
                default -> Web.flash(request, "error", "未知操作");
            }
        } catch (ApiSupport.ApiException e) {
            Web.flash(request, "error", e.getMessage());
        } catch (Exception e) {
            getServletContext().log("投放商操作失败", e);
            Web.flash(request, "error", "操作失败，请稍后重试");
        }
        response.sendRedirect(back);
    }

    private void start(HttpServletRequest request, long campaignId, long memberId, long merchantId) throws Exception {
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                Map<String, Object> row = lock(conn, campaignId, memberId, merchantId);
                if (row == null) {
                    throw new ApiSupport.ApiException(404, "NOT_FOUND", "广告不存在");
                }
                String status = String.valueOf(row.get("status"));
                if (!"APPROVED".equals(status) && !"PAUSED".equals(status)) {
                    throw new ApiSupport.ApiException(409, "INVALID_STATUS", "当前状态不能启动投放");
                }
                BigDecimal remaining = ((BigDecimal) row.get("budget_total")).subtract((BigDecimal) row.get("budget_spent"));
                if (remaining.compareTo(new BigDecimal("0.0001")) <= 0) {
                    throw new ApiSupport.ApiException(409, "NO_BUDGET", "可用预算不足，请先追加预算");
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE ad_campaign SET status='ACTIVE', launched_at=COALESCE(launched_at, NOW()), paused_at=NULL, " +
                                "updated_at=NOW() WHERE id=?")) {
                    ps.setLong(1, campaignId);
                    ps.executeUpdate();
                }
                conn.commit();
                Web.flash(request, "success", "广告已启动投放，将在媒体广告位参与精准匹配");
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        }
    }

    private void pause(HttpServletRequest request, long campaignId, long memberId, long merchantId) throws Exception {
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                Map<String, Object> row = lock(conn, campaignId, memberId, merchantId);
                if (row == null) {
                    throw new ApiSupport.ApiException(404, "NOT_FOUND", "广告不存在");
                }
                if (!"ACTIVE".equals(row.get("status"))) {
                    throw new ApiSupport.ApiException(409, "INVALID_STATUS", "只有在投广告可以暂停");
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE ad_campaign SET status='PAUSED', paused_at=NOW(), updated_at=NOW() WHERE id=?")) {
                    ps.setLong(1, campaignId);
                    ps.executeUpdate();
                }
                conn.commit();
                Web.flash(request, "success", "广告已暂停投放");
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        }
    }

    private void addBudget(HttpServletRequest request, long campaignId, long memberId, long merchantId) throws Exception {
        BigDecimal amount = Web.decimalParam(request, "amount");
        if (amount == null || amount.compareTo(BigDecimal.ZERO) <= 0 || amount.compareTo(new BigDecimal("100000000")) > 0) {
            throw new ApiSupport.ApiException(400, "BAD_AMOUNT", "追加预算必须是大于 0 的金额");
        }
        amount = amount.setScale(4, RoundingMode.HALF_UP);
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                Map<String, Object> row = lock(conn, campaignId, memberId, merchantId);
                if (row == null) {
                    throw new ApiSupport.ApiException(404, "NOT_FOUND", "广告不存在");
                }
                String status = String.valueOf(row.get("status"));
                if (!"APPROVED".equals(status) && !"ACTIVE".equals(status) && !"PAUSED".equals(status)
                        && !"COMPLETED".equals(status)) {
                    throw new ApiSupport.ApiException(409, "INVALID_STATUS", "当前状态不能追加预算");
                }
                BigDecimal newTotal = ((BigDecimal) row.get("budget_total")).add(amount);
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE ad_campaign SET budget_total=?, status=?, completed_at=NULL, updated_at=NOW() WHERE id=?")) {
                    ps.setBigDecimal(1, newTotal);
                    ps.setString(2, "COMPLETED".equals(status) ? "APPROVED" : status);
                    ps.setLong(3, campaignId);
                    ps.executeUpdate();
                }
                conn.commit();
                Web.flash(request, "success", "预算已追加 ¥" + amount.setScale(2, RoundingMode.HALF_UP)
                        + ("COMPLETED".equals(status) ? "，广告已恢复为待投放，请重新启动" : ""));
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        }
    }

    private Map<String, Object> lock(Connection conn, long campaignId, long memberId, long merchantId) throws Exception {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT * FROM ad_campaign WHERE id=? AND member_id=? AND merchant_id=? FOR UPDATE")) {
            ps.setLong(1, campaignId);
            ps.setLong(2, memberId);
            ps.setLong(3, merchantId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    Map<String, Object> row = new java.util.LinkedHashMap<>();
                    row.put("id", rs.getLong("id"));
                    row.put("status", rs.getString("status"));
                    row.put("budget_total", rs.getBigDecimal("budget_total"));
                    row.put("budget_spent", rs.getBigDecimal("budget_spent"));
                    return row;
                }
            }
        }
        return null;
    }
}
