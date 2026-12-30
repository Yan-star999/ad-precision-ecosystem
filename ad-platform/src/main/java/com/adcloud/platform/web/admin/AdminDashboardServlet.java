package com.adcloud.platform.web.admin;

import com.adcloud.platform.db.Db;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/admin", "/admin/"})
public class AdminDashboardServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        Map<String, Object> summary = Db.queryOne(
                "SELECT " +
                        "(SELECT COUNT(*) FROM member WHERE status='ACTIVE') AS active_members, " +
                        "(SELECT COUNT(*) FROM member WHERE type='ECOMMERCE') AS ecommerce_members, " +
                        "(SELECT COUNT(*) FROM member WHERE type='MEDIA') AS media_members, " +
                        "(SELECT COUNT(*) FROM ad_campaign WHERE status='ACTIVE') AS active_campaigns, " +
                        "(SELECT COUNT(*) FROM ad_campaign WHERE status='PENDING') AS pending_campaigns, " +
                        "(SELECT COUNT(*) FROM ad_campaign WHERE status='REJECTED') AS rejected_campaigns, " +
                        "(SELECT COUNT(*) FROM ad_slot WHERE status='ENABLED') AS active_slots, " +
                        "(SELECT COALESCE(SUM(budget_total),0) FROM ad_campaign WHERE status IN ('ACTIVE','PAUSED','APPROVED')) AS total_budgets, " +
                        "(SELECT COALESCE(SUM(budget_spent),0) FROM ad_campaign WHERE status IN ('ACTIVE','PAUSED','APPROVED')) AS total_spent, " +
                        "(SELECT COUNT(*) FROM ad_impression WHERE event_time >= CURDATE()) AS today_impressions, " +
                        "(SELECT COUNT(*) FROM ad_click WHERE event_time >= CURDATE()) AS today_clicks, " +
                        "(SELECT COALESCE(SUM(cost),0) FROM billing_record WHERE created_at >= CURDATE()) AS today_spend, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM billing_record WHERE settlement_id IS NULL) AS unsettled_income, " +
                        "(SELECT COALESCE(SUM(platform_fee),0) FROM billing_record WHERE settlement_id IS NULL) AS unsettled_fee, " +
                        "(SELECT COUNT(*) FROM ad_impression) AS total_impressions, " +
                        "(SELECT COUNT(*) FROM ad_click) AS total_clicks");
        request.setAttribute("summary", summary == null ? new LinkedHashMap<>() : summary);

        List<Map<String, Object>> pending = Db.query(
                "SELECT c.id, c.name, c.category, c.budget_total, c.submitted_at, c.source, c.product_name, " +
                        "u.display_name AS advertiser_name, u.merchant_name, cr.title, cr.subtitle, cr.image_url " +
                        "FROM ad_campaign c JOIN ad_creative cr ON cr.campaign_id=c.id " +
                        "JOIN platform_user u ON u.id=c.advertiser_id " +
                        "WHERE c.status='PENDING' ORDER BY c.submitted_at ASC LIMIT 5");
        request.setAttribute("pendingCampaigns", pending);

        List<Map<String, Object>> mediaStats = Db.query(
                "SELECT m.id, m.name, m.type, " +
                        "(SELECT COUNT(*) FROM ad_request r WHERE r.member_id=m.id) AS requests, " +
                        "(SELECT COUNT(*) FROM ad_impression i WHERE i.member_id=m.id) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click k WHERE k.member_id=m.id) AS clicks, " +
                        "(SELECT COALESCE(SUM(b.cost),0) FROM billing_record b WHERE b.member_id=m.id) AS gross, " +
                        "(SELECT COALESCE(SUM(b.media_income),0) FROM billing_record b WHERE b.member_id=m.id) AS income " +
                        "FROM member m WHERE m.type='MEDIA' ORDER BY gross DESC, m.id ASC");
        request.setAttribute("mediaStats", mediaStats);

        List<Map<String, Object>> daily = buildDailySeries();
        request.setAttribute("dailySeries", daily);

        List<Map<String, Object>> recentAudits = Db.query(
                "SELECT a.action, a.remark, a.created_at, c.id AS campaign_id, c.name AS campaign_name, " +
                        "u.display_name AS admin_name FROM campaign_audit a " +
                        "JOIN ad_campaign c ON c.id=a.campaign_id " +
                        "LEFT JOIN platform_user u ON u.id=a.admin_id " +
                        "ORDER BY a.created_at DESC, a.id DESC LIMIT 6");
        request.setAttribute("recentAudits", recentAudits);
        request.setAttribute("activeNav", "dashboard");
        request.getRequestDispatcher("/WEB-INF/jsp/admin/dashboard.jsp").forward(request, response);
    }

    private List<Map<String, Object>> buildDailySeries() {
        LocalDate today = LocalDate.now();
        List<Map<String, Object>> rows = new ArrayList<>();
        for (int i = 6; i >= 0; i--) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("date", today.minusDays(i).toString());
            item.put("label", today.minusDays(i).format(DateTimeFormatter.ofPattern("MM-dd")));
            rows.add(item);
        }
        Map<String, Long> impressions = dailyCounts("SELECT DATE(event_time) AS d, COUNT(*) AS c FROM ad_impression " +
                "WHERE event_time >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) GROUP BY DATE(event_time)");
        Map<String, Long> clicks = dailyCounts("SELECT DATE(event_time) AS d, COUNT(*) AS c FROM ad_click " +
                "WHERE event_time >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) GROUP BY DATE(event_time)");
        Map<String, BigDecimal> spends = dailySums("SELECT DATE(created_at) AS d, COALESCE(SUM(cost),0) AS c FROM billing_record " +
                "WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) GROUP BY DATE(created_at)");
        long maxImp = 1;
        long maxClick = 1;
        BigDecimal maxSpend = BigDecimal.ONE;
        for (Map<String, Object> row : rows) {
            String date = (String) row.get("date");
            long imp = impressions.getOrDefault(date, 0L);
            long click = clicks.getOrDefault(date, 0L);
            BigDecimal spend = spends.getOrDefault(date, BigDecimal.ZERO);
            row.put("impressions", imp);
            row.put("clicks", click);
            row.put("spend", spend);
            maxImp = Math.max(maxImp, imp);
            maxClick = Math.max(maxClick, click);
            if (spend.compareTo(maxSpend) > 0) {
                maxSpend = spend;
            }
        }
        for (Map<String, Object> row : rows) {
            row.put("impHeight", Math.max(4, Math.round(((Number) row.get("impressions")).doubleValue() * 100 / maxImp)));
            row.put("clickHeight", Math.max(4, Math.round(((Number) row.get("clicks")).doubleValue() * 100 / maxClick)));
            row.put("spendHeight", Math.max(4, ((BigDecimal) row.get("spend")).multiply(new BigDecimal("100"))
                    .divide(maxSpend, 0, java.math.RoundingMode.HALF_UP).intValue()));
        }
        return rows;
    }

    private Map<String, Long> dailyCounts(String sql) {
        Map<String, Long> map = new HashMap<>();
        for (Map<String, Object> row : Db.query(sql)) {
            map.put(String.valueOf(row.get("d")).substring(0, 10), ((Number) row.get("c")).longValue());
        }
        return map;
    }

    private Map<String, BigDecimal> dailySums(String sql) {
        Map<String, BigDecimal> map = new HashMap<>();
        for (Map<String, Object> row : Db.query(sql)) {
            map.put(String.valueOf(row.get("d")).substring(0, 10), (BigDecimal) row.get("c"));
        }
        return map;
    }
}
