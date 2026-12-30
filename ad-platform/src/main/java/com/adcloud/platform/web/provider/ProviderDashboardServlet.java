package com.adcloud.platform.web.provider;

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

@WebServlet(urlPatterns = {"/provider", "/provider/"})
public class ProviderDashboardServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        Map<String, Object> member = Db.queryOne("SELECT * FROM member WHERE id=?", memberId);
        if (member == null) {
            request.getSession().invalidate();
            response.sendRedirect(request.getContextPath() + "/login?role=SLOT_PROVIDER");
            return;
        }
        Map<String, Object> summary = Db.queryOne(
                "SELECT " +
                        "(SELECT COUNT(*) FROM ad_slot WHERE member_id=? AND status='ENABLED') AS enabled_slots, " +
                        "(SELECT COUNT(*) FROM ad_slot WHERE member_id=?) AS total_slots, " +
                        "(SELECT COUNT(*) FROM ad_request WHERE member_id=?) AS ad_requests, " +
                        "(SELECT COUNT(*) FROM ad_impression WHERE member_id=?) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click WHERE member_id=?) AS clicks, " +
                        "(SELECT COALESCE(SUM(cost),0) FROM billing_record WHERE member_id=?) AS gross, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM billing_record WHERE member_id=?) AS income, " +
                        "(SELECT COALESCE(SUM(platform_fee),0) FROM billing_record WHERE member_id=?) AS platform_fee, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM billing_record WHERE member_id=? AND settlement_id IS NULL) AS unsettled_income, " +
                        "(SELECT COUNT(*) FROM ad_request WHERE member_id=? AND created_at >= CURDATE()) AS today_requests",
                memberId, memberId, memberId, memberId, memberId, memberId, memberId, memberId, memberId, memberId);
        request.setAttribute("summary", summary == null ? new LinkedHashMap<>() : summary);
        request.setAttribute("member", member);

        List<Map<String, Object>> slots = Db.query(
                "SELECT s.*, " +
                        "(SELECT COUNT(*) FROM ad_request r WHERE r.slot_id=s.id) AS requests, " +
                        "(SELECT COUNT(*) FROM ad_impression i WHERE i.slot_id=s.id) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click k WHERE k.slot_id=s.id) AS clicks, " +
                        "(SELECT COALESCE(SUM(b.media_income),0) FROM billing_record b WHERE b.slot_id=s.id) AS income " +
                        "FROM ad_slot s WHERE s.member_id=? ORDER BY s.id ASC", memberId);
        request.setAttribute("slots", slots);

        List<Map<String, Object>> topCampaigns = Db.query(
                "SELECT c.id, c.name, c.category, u.merchant_name, COUNT(b.id) AS events, " +
                        "COALESCE(SUM(b.cost),0) AS gross, COALESCE(SUM(b.media_income),0) AS income " +
                        "FROM billing_record b JOIN ad_campaign c ON c.id=b.campaign_id JOIN platform_user u ON u.id=c.advertiser_id " +
                        "WHERE b.member_id=? GROUP BY c.id, c.name, c.category, u.merchant_name " +
                        "ORDER BY income DESC LIMIT 5", memberId);
        request.setAttribute("topCampaigns", topCampaigns);

        List<Map<String, Object>> settlements = Db.query(
                "SELECT * FROM settlement WHERE member_id=? ORDER BY id DESC LIMIT 3", memberId);
        request.setAttribute("settlements", settlements);
        request.setAttribute("dailySeries", dailySeries(memberId));
        request.setAttribute("activeNav", "dashboard");
        request.getRequestDispatcher("/WEB-INF/jsp/provider/dashboard.jsp").forward(request, response);
    }

    private List<Map<String, Object>> dailySeries(long memberId) {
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
                "SELECT DATE(event_time) d, COUNT(*) c FROM ad_impression WHERE member_id=? AND event_time >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) GROUP BY DATE(event_time)",
                memberId)) {
            impressions.put(String.valueOf(row.get("d")).substring(0, 10), ((Number) row.get("c")).longValue());
        }
        Map<String, Long> clicks = new HashMap<>();
        for (Map<String, Object> row : Db.query(
                "SELECT DATE(event_time) d, COUNT(*) c FROM ad_click WHERE member_id=? AND event_time >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) GROUP BY DATE(event_time)",
                memberId)) {
            clicks.put(String.valueOf(row.get("d")).substring(0, 10), ((Number) row.get("c")).longValue());
        }
        Map<String, BigDecimal> incomes = new HashMap<>();
        for (Map<String, Object> row : Db.query(
                "SELECT DATE(created_at) d, COALESCE(SUM(media_income),0) c FROM billing_record WHERE member_id=? AND created_at >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) GROUP BY DATE(created_at)",
                memberId)) {
            incomes.put(String.valueOf(row.get("d")).substring(0, 10), (BigDecimal) row.get("c"));
        }
        long maxImp = 1;
        long maxClick = 1;
        BigDecimal maxIncome = BigDecimal.ONE;
        for (Map<String, Object> row : rows) {
            String date = (String) row.get("date");
            long imp = impressions.getOrDefault(date, 0L);
            long click = clicks.getOrDefault(date, 0L);
            BigDecimal income = incomes.getOrDefault(date, BigDecimal.ZERO);
            row.put("impressions", imp);
            row.put("clicks", click);
            row.put("income", income);
            maxImp = Math.max(maxImp, imp);
            maxClick = Math.max(maxClick, click);
            if (income.compareTo(maxIncome) > 0) {
                maxIncome = income;
            }
        }
        for (Map<String, Object> row : rows) {
            row.put("impHeight", Math.max(4, Math.round(((Number) row.get("impressions")).doubleValue() * 100 / maxImp)));
            row.put("clickHeight", Math.max(4, Math.round(((Number) row.get("clicks")).doubleValue() * 100 / maxClick)));
            row.put("incomeHeight", Math.max(4, ((BigDecimal) row.get("income")).multiply(new BigDecimal("100"))
                    .divide(maxIncome, 0, RoundingMode.HALF_UP).intValue()));
        }
        return rows;
    }
}
