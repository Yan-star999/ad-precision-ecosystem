package com.adcloud.platform.web.admin;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/admin/campaigns", "/admin/campaign", "/admin/campaign/review"})
public class AdminCampaignServlet extends HttpServlet {

    private static final List<String> STATUSES = Arrays.asList("ALL", "PENDING", "APPROVED", "ACTIVE", "PAUSED", "REJECTED", "COMPLETED");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String path = request.getRequestURI().substring(request.getContextPath().length());
        if (path.endsWith("/campaign")) {
            detail(request, response);
            return;
        }
        if (path.endsWith("/review")) {
            response.sendRedirect(request.getContextPath() + "/admin/campaigns");
            return;
        }
        list(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String path = request.getRequestURI().substring(request.getContextPath().length());
        if (!path.endsWith("/review")) {
            response.sendError(404);
            return;
        }
        long campaignId = Web.longParam(request, "campaignId", 0);
        String action = Web.param(request, "action").toUpperCase();
        String remark = Web.param(request, "remark");
        @SuppressWarnings("unchecked")
        Map<String, Object> admin = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        if (campaignId <= 0 || admin == null) {
            response.sendError(400);
            return;
        }
        if (!"APPROVE".equals(action) && !"REJECT".equals(action)) {
            Web.flash(request, "error", "未知的审核操作");
            response.sendRedirect(request.getContextPath() + "/admin/campaign?id=" + campaignId);
            return;
        }
        if ("REJECT".equals(action) && remark.isEmpty()) {
            Web.flash(request, "error", "驳回广告时请填写原因");
            response.sendRedirect(request.getContextPath() + "/admin/campaign?id=" + campaignId);
            return;
        }
        if (remark.length() > 200) {
            Web.flash(request, "error", "审核意见不能超过 200 字");
            response.sendRedirect(request.getContextPath() + "/admin/campaign?id=" + campaignId);
            return;
        }
        LocalDateTime now = LocalDateTime.now();
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                String currentStatus = null;
                try (PreparedStatement ps = conn.prepareStatement("SELECT status FROM ad_campaign WHERE id = ? FOR UPDATE")) {
                    ps.setLong(1, campaignId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            currentStatus = rs.getString(1);
                        }
                    }
                }
                if (currentStatus == null) {
                    conn.rollback();
                    Web.flash(request, "error", "广告不存在");
                    response.sendRedirect(request.getContextPath() + "/admin/campaigns");
                    return;
                }
                if (!"PENDING".equals(currentStatus)) {
                    conn.rollback();
                    Web.flash(request, "error", "该广告当前状态为 " + currentStatus + "，不能重复审核");
                    response.sendRedirect(request.getContextPath() + "/admin/campaign?id=" + campaignId);
                    return;
                }
                String newStatus = "APPROVE".equals(action) ? "APPROVED" : "REJECTED";
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE ad_campaign SET status=?, audit_remark=?, reviewed_by=?, reviewed_at=?, updated_at=? WHERE id=?")) {
                    ps.setString(1, newStatus);
                    ps.setString(2, "APPROVE".equals(action) ? (remark.isEmpty() ? null : remark) : remark);
                    ps.setObject(3, admin.get("id"));
                    ps.setObject(4, now);
                    ps.setObject(5, now);
                    ps.setLong(6, campaignId);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO campaign_audit (campaign_id, admin_id, action, remark, created_at) VALUES (?,?,?,?,?)")) {
                    ps.setLong(1, campaignId);
                    ps.setLong(2, ((Number) admin.get("id")).longValue());
                    ps.setString(3, "APPROVE".equals(action) ? "APPROVED" : "REJECTED");
                    ps.setString(4, remark.isEmpty() ? ("APPROVE".equals(action) ? "审核通过" : "") : remark);
                    ps.setObject(5, now);
                    ps.executeUpdate();
                }
                conn.commit();
                Web.flash(request, "success", "APPROVE".equals(action)
                        ? "审核通过，广告已进入待投放状态，等待投放商启动投放"
                        : "广告已驳回，投放商可修改素材后重新提交");
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        } catch (Exception e) {
            getServletContext().log("广告审核失败", e);
            Web.flash(request, "error", "审核操作失败，请稍后重试");
        }
        response.sendRedirect(request.getContextPath() + "/admin/campaign?id=" + campaignId);
    }

    private void list(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String status = Web.param(request, "status").toUpperCase();
        if (!STATUSES.contains(status)) {
            status = "PENDING";
        }
        String keyword = Web.param(request, "q");
        Map<String, Object> counts = new LinkedHashMap<>();
        for (String s : STATUSES) {
            counts.put(s, 0L);
        }
        for (Map<String, Object> row : Db.query("SELECT status, COUNT(*) AS c FROM ad_campaign GROUP BY status")) {
            counts.put(String.valueOf(row.get("status")), ((Number) row.get("c")).longValue());
        }
        long total = 0;
        for (Map.Entry<String, Object> e : counts.entrySet()) {
            if (!"ALL".equals(e.getKey())) {
                total += ((Number) e.getValue()).longValue();
            }
        }
        counts.put("ALL", total);

        StringBuilder sql = new StringBuilder(
                "SELECT c.*, cr.title, cr.subtitle, cr.image_url, u.display_name AS advertiser_name, u.merchant_name, " +
                        "m.name AS member_name FROM ad_campaign c " +
                        "JOIN ad_creative cr ON cr.campaign_id=c.id " +
                        "JOIN platform_user u ON u.id=c.advertiser_id " +
                        "JOIN member m ON m.id=c.member_id WHERE 1=1 ");
        List<Object> params = new ArrayList<>();
        if (!"ALL".equals(status)) {
            sql.append(" AND c.status = ?");
            params.add(status);
        }
        if (!keyword.isEmpty()) {
            sql.append(" AND (c.name LIKE ? OR c.product_name LIKE ? OR u.display_name LIKE ? OR u.merchant_name LIKE ?)");
            String like = "%" + keyword + "%";
            params.add(like);
            params.add(like);
            params.add(like);
            params.add(like);
        }
        sql.append(" ORDER BY c.submitted_at DESC, c.id DESC LIMIT 200");
        List<Map<String, Object>> campaigns = Db.query(sql.toString(), params.toArray());
        request.setAttribute("campaigns", campaigns);
        request.setAttribute("counts", counts);
        request.setAttribute("status", status);
        request.setAttribute("keyword", keyword);
        request.setAttribute("statuses", STATUSES);
        request.setAttribute("activeNav", "campaigns");
        request.getRequestDispatcher("/WEB-INF/jsp/admin/campaigns.jsp").forward(request, response);
    }

    private void detail(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        long id = Web.longParam(request, "id", 0);
        Map<String, Object> campaign = Db.queryOne(
                "SELECT c.*, cr.title, cr.subtitle, cr.image_url, cr.landing_url, cr.created_at AS creative_created_at, " +
                        "u.username AS advertiser_username, u.display_name AS advertiser_name, u.merchant_name, " +
                        "m.name AS member_name, m.member_code, r.display_name AS reviewer_name " +
                        "FROM ad_campaign c JOIN ad_creative cr ON cr.campaign_id=c.id " +
                        "JOIN platform_user u ON u.id=c.advertiser_id JOIN member m ON m.id=c.member_id " +
                        "LEFT JOIN platform_user r ON r.id=c.reviewed_by WHERE c.id=?", id);
        if (campaign == null) {
            response.sendError(404);
            return;
        }
        Map<String, Object> perf = Db.queryOne(
                "SELECT " +
                        "(SELECT COUNT(*) FROM ad_impression WHERE campaign_id=?) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click WHERE campaign_id=?) AS clicks, " +
                        "(SELECT COALESCE(SUM(cost),0) FROM billing_record WHERE campaign_id=?) AS spend, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM billing_record WHERE campaign_id=?) AS media_income, " +
                        "(SELECT COUNT(*) FROM ad_request WHERE JSON_CONTAINS(served_campaign_ids, ?)) AS served_requests",
                id, id, id, id, String.valueOf(id));
        List<Map<String, Object>> audits = Db.query(
                "SELECT a.*, u.display_name AS admin_name FROM campaign_audit a " +
                        "LEFT JOIN platform_user u ON u.id=a.admin_id WHERE a.campaign_id=? ORDER BY a.created_at DESC, a.id DESC", id);
        List<Map<String, Object>> recentRequests = Db.query(
                "SELECT r.request_id, r.user_key, r.created_at, m.name AS media_name, s.name AS slot_name " +
                        "FROM ad_request r JOIN member m ON m.id=r.member_id JOIN ad_slot s ON s.id=r.slot_id " +
                        "WHERE JSON_CONTAINS(r.served_campaign_ids, ?) ORDER BY r.created_at DESC LIMIT 8", String.valueOf(id));
        request.setAttribute("campaign", campaign);
        request.setAttribute("perf", perf == null ? new LinkedHashMap<>() : perf);
        request.setAttribute("audits", audits);
        request.setAttribute("recentRequests", recentRequests);
        request.setAttribute("activeNav", "campaigns");
        request.getRequestDispatcher("/WEB-INF/jsp/admin/campaign.jsp").forward(request, response);
    }
}
