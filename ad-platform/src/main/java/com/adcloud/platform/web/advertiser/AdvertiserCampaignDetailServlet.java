package com.adcloud.platform.web.advertiser;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/advertiser/campaign")
public class AdvertiserCampaignDetailServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        long merchantId = ((Number) user.get("merchant_id")).longValue();
        long id = Web.longParam(request, "id", 0);
        Map<String, Object> campaign = Db.queryOne(
                "SELECT c.*, cr.title, cr.subtitle, cr.image_url, cr.landing_url, m.name AS ecommerce_name " +
                        "FROM ad_campaign c JOIN ad_creative cr ON cr.campaign_id=c.id JOIN member m ON m.id=c.member_id " +
                        "WHERE c.id=? AND c.member_id=? AND c.merchant_id=?", id, memberId, merchantId);
        if (campaign == null) {
            response.sendError(404);
            return;
        }
        Map<String, Object> perf = Db.queryOne(
                "SELECT " +
                        "(SELECT COUNT(*) FROM ad_impression WHERE campaign_id=?) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click WHERE campaign_id=?) AS clicks, " +
                        "(SELECT COALESCE(SUM(cost),0) FROM billing_record WHERE campaign_id=?) AS spend, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM billing_record WHERE campaign_id=?) AS media_income",
                id, id, id, id);
        List<Map<String, Object>> audits = Db.query(
                "SELECT a.*, u.display_name AS admin_name FROM campaign_audit a " +
                        "LEFT JOIN platform_user u ON u.id=a.admin_id WHERE a.campaign_id=? ORDER BY a.created_at DESC, a.id DESC", id);
        List<String> allowedStatuses = List.of("APPROVED", "ACTIVE", "PAUSED", "REJECTED", "PENDING", "COMPLETED");
        request.setAttribute("campaign", campaign);
        request.setAttribute("perf", perf == null ? new LinkedHashMap<>() : perf);
        request.setAttribute("audits", audits);
        request.setAttribute("dailySeries", AdvertiserDashboardServlet.dailySeries(memberId, merchantId, id));
        request.setAttribute("allowedStatuses", allowedStatuses);
        request.setAttribute("activeNav", "campaigns");
        request.getRequestDispatcher("/WEB-INF/jsp/advertiser/campaign.jsp").forward(request, response);
    }
}
