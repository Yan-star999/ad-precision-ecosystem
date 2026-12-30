package com.adcloud.platform.web.advertiser;

import com.adcloud.platform.db.Db;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/advertiser", "/advertiser/"})
public class AdvertiserDashboardServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        long merchantId = ((Number) user.get("merchant_id")).longValue();

        Map<String, Object> summary = Db.queryOne(
                "SELECT COUNT(*) AS total_campaigns, " +
                        "COALESCE(SUM(CASE WHEN status='ACTIVE' THEN 1 ELSE 0 END),0) AS active_count, " +
                        "COALESCE(SUM(CASE WHEN status='PENDING' THEN 1 ELSE 0 END),0) AS pending_count, " +
                        "COALESCE(SUM(CASE WHEN status='APPROVED' THEN 1 ELSE 0 END),0) AS approved_count, " +
                        "COALESCE(SUM(CASE WHEN status='PAUSED' THEN 1 ELSE 0 END),0) AS paused_count, " +
                        "COALESCE(SUM(CASE WHEN status='REJECTED' THEN 1 ELSE 0 END),0) AS rejected_count, " +
                        "COALESCE(SUM(CASE WHEN status='COMPLETED' THEN 1 ELSE 0 END),0) AS completed_count, " +
                        "COALESCE(SUM(CASE WHEN status IN ('ACTIVE','PAUSED','APPROVED') THEN budget_total ELSE 0 END),0) AS managed_budget, " +
                        "COALESCE(SUM(budget_spent),0) AS total_spent " +
                        "FROM ad_campaign WHERE member_id=? AND merchant_id=?", memberId, merchantId);
        request.setAttribute("summary", summary == null ? new LinkedHashMap<>() : summary);

        Map<String, Object> perf = Db.queryOne(
                "SELECT " +
                        "(SELECT COUNT(*) FROM ad_impression i JOIN ad_campaign c ON c.id=i.campaign_id " +
                        " WHERE c.member_id=? AND c.merchant_id=?) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click k JOIN ad_campaign c ON c.id=k.campaign_id " +
                        " WHERE c.member_id=? AND c.merchant_id=?) AS clicks, " +
                        "(SELECT COALESCE(SUM(b.cost),0) FROM billing_record b JOIN ad_campaign c ON c.id=b.campaign_id " +
                        " WHERE c.member_id=? AND c.merchant_id=?) AS spend",
                memberId, merchantId, memberId, merchantId, memberId, merchantId);
        request.setAttribute("perf", perf == null ? new LinkedHashMap<>() : perf);
        request.setAttribute("dailySeries", dailySeries(memberId, merchantId));

        List<Map<String, Object>> campaigns = Db.query(
                "SELECT c.*, cr.title, cr.subtitle, cr.image_url, " +
                        "(SELECT COUNT(*) FROM ad_impression i WHERE i.campaign_id=c.id) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click k WHERE k.campaign_id=c.id) AS clicks, " +
                        "(SELECT COALESCE(SUM(b.cost),0) FROM billing_record b WHERE b.campaign_id=c.id) AS spend " +
                        "FROM ad_campaign c JOIN ad_creative cr ON cr.campaign_id=c.id " +
                        "WHERE c.member_id=? AND c.merchant_id=? ORDER BY c.updated_at DESC, c.id DESC LIMIT 6",
                memberId, merchantId);
        request.setAttribute("campaigns", campaigns);
        request.setAttribute("activeNav", "dashboard");
        request.getRequestDispatcher("/WEB-INF/jsp/advertiser/dashboard.jsp").forward(request, response);
    }

    static List<Map<String, Object>> dailySeries(long memberId, long merchantId, long campaignId) {
        LocalDate today = LocalDate.now();
        List<Map<String, Object>> rows = new ArrayList<>();
        for (int i = 6; i >= 0; i--) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("date", today.minusDays(i).toString());
            item.put("label", today.minusDays(i).format(DateTimeFormatter.ofPattern("MM-dd")));
            rows.add(item);
        }
        Map<String, Long> impressions = new HashMap<>();
        for (Map<String, Object> row : Db.query(
                "SELECT DATE(i.event_time) d, COUNT(*) c FROM ad_impression i JOIN ad_campaign c ON c.id=i.campaign_id " +
                        "WHERE c.member_id=? AND c.merchant_id=? AND c.id=? AND i.event_time >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) " +
                        "GROUP BY DATE(i.event_time)", memberId, merchantId, campaignId)) {
            impressions.put(String.valueOf(row.get("d")).substring(0, 10), ((Number) row.get("c")).longValue());
        }
        Map<String, Long> clicks = new HashMap<>();
        for (Map<String, Object> row : Db.query(
                "SELECT DATE(k.event_time) d, COUNT(*) c FROM ad_click k JOIN ad_campaign c ON c.id=k.campaign_id " +
                        "WHERE c.member_id=? AND c.merchant_id=? AND c.id=? AND k.event_time >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) " +
                        "GROUP BY DATE(k.event_time)", memberId, merchantId, campaignId)) {
            clicks.put(String.valueOf(row.get("d")).substring(0, 10), ((Number) row.get("c")).longValue());
        }
        Map<String, BigDecimal> spends = new HashMap<>();
        for (Map<String, Object> row : Db.query(
                "SELECT DATE(b.created_at) d, COALESCE(SUM(b.cost),0) c FROM billing_record b JOIN ad_campaign c ON c.id=b.campaign_id " +
                        "WHERE c.member_id=? AND c.merchant_id=? AND c.id=? AND b.created_at >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) " +
                        "GROUP BY DATE(b.created_at)", memberId, merchantId, campaignId)) {
            spends.put(String.valueOf(row.get("d")).substring(0, 10), (BigDecimal) row.get("c"));
        }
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
                    .divide(maxSpend, 0, RoundingMode.HALF_UP).intValue()));
        }
        return rows;
    }

    static List<Map<String, Object>> dailySeries(long memberId, long merchantId) {
        LocalDate today = LocalDate.now();
        List<Map<String, Object>> rows = new ArrayList<>();
        for (int i = 6; i >= 0; i--) {
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("date", today.minusDays(i).toString());
            item.put("label", today.minusDays(i).format(DateTimeFormatter.ofPattern("MM-dd")));
            rows.add(item);
        }
        Map<String, Long> impressions = new HashMap<>();
        for (Map<String, Object> row : Db.query(
                "SELECT DATE(i.event_time) d, COUNT(*) c FROM ad_impression i JOIN ad_campaign c ON c.id=i.campaign_id " +
                        "WHERE c.member_id=? AND c.merchant_id=? AND i.event_time >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) " +
                        "GROUP BY DATE(i.event_time)", memberId, merchantId)) {
            impressions.put(String.valueOf(row.get("d")).substring(0, 10), ((Number) row.get("c")).longValue());
        }
        Map<String, Long> clicks = new HashMap<>();
        for (Map<String, Object> row : Db.query(
                "SELECT DATE(k.event_time) d, COUNT(*) c FROM ad_click k JOIN ad_campaign c ON c.id=k.campaign_id " +
                        "WHERE c.member_id=? AND c.merchant_id=? AND k.event_time >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) " +
                        "GROUP BY DATE(k.event_time)", memberId, merchantId)) {
            clicks.put(String.valueOf(row.get("d")).substring(0, 10), ((Number) row.get("c")).longValue());
        }
        Map<String, BigDecimal> spends = new HashMap<>();
        for (Map<String, Object> row : Db.query(
                "SELECT DATE(b.created_at) d, COALESCE(SUM(b.cost),0) c FROM billing_record b JOIN ad_campaign c ON c.id=b.campaign_id " +
                        "WHERE c.member_id=? AND c.merchant_id=? AND b.created_at >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) " +
                        "GROUP BY DATE(b.created_at)", memberId, merchantId)) {
            spends.put(String.valueOf(row.get("d")).substring(0, 10), (BigDecimal) row.get("c"));
        }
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
                    .divide(maxSpend, 0, RoundingMode.HALF_UP).intValue()));
        }
        return rows;
    }
}
