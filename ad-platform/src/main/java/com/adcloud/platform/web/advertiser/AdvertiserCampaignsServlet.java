package com.adcloud.platform.web.advertiser;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/advertiser/campaigns")
public class AdvertiserCampaignsServlet extends HttpServlet {

    private static final List<String> STATUSES = Arrays.asList("ALL", "PENDING", "APPROVED", "ACTIVE", "PAUSED", "REJECTED", "COMPLETED");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        long merchantId = ((Number) user.get("merchant_id")).longValue();

        String status = Web.param(request, "status").toUpperCase();
        if (!STATUSES.contains(status)) {
            status = "ALL";
        }
        String keyword = Web.param(request, "q");
        Map<String, Object> counts = new LinkedHashMap<>();
        for (String s : STATUSES) {
            counts.put(s, 0L);
        }
        long total = 0;
        for (Map<String, Object> row : Db.query(
                "SELECT status, COUNT(*) c FROM ad_campaign WHERE member_id=? AND merchant_id=? GROUP BY status", memberId, merchantId)) {
            long c = ((Number) row.get("c")).longValue();
            counts.put(String.valueOf(row.get("status")), c);
            total += c;
        }
        counts.put("ALL", total);

        StringBuilder sql = new StringBuilder(
                "SELECT c.*, cr.title, cr.subtitle, cr.image_url, " +
                        "(SELECT COUNT(*) FROM ad_impression i WHERE i.campaign_id=c.id) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click k WHERE k.campaign_id=c.id) AS clicks, " +
                        "(SELECT COALESCE(SUM(b.cost),0) FROM billing_record b WHERE b.campaign_id=c.id) AS spend " +
                        "FROM ad_campaign c JOIN ad_creative cr ON cr.campaign_id=c.id " +
                        "WHERE c.member_id=? AND c.merchant_id=? ");
        List<Object> params = new ArrayList<>();
        params.add(memberId);
        params.add(merchantId);
        if (!"ALL".equals(status)) {
            sql.append("AND c.status=? ");
            params.add(status);
        }
        if (!keyword.isEmpty()) {
            sql.append("AND (c.name LIKE ? OR c.product_name LIKE ? OR cr.title LIKE ?) ");
            String like = "%" + keyword + "%";
            params.add(like);
            params.add(like);
            params.add(like);
        }
        sql.append("ORDER BY c.updated_at DESC, c.id DESC LIMIT 200");
        List<Map<String, Object>> campaigns = Db.query(sql.toString(), params.toArray());

        request.setAttribute("campaigns", campaigns);
        request.setAttribute("counts", counts);
        request.setAttribute("status", status);
        request.setAttribute("keyword", keyword);
        request.setAttribute("statuses", STATUSES);
        request.setAttribute("activeNav", "campaigns");
        request.getRequestDispatcher("/WEB-INF/jsp/advertiser/campaigns.jsp").forward(request, response);
    }
}
