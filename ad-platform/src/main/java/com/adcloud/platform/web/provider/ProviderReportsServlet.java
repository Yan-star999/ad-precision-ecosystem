package com.adcloud.platform.web.provider;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/provider/reports")
public class ProviderReportsServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        LocalDate today = LocalDate.now();
        LocalDate from = parseDate(Web.param(request, "from"), today.minusDays(29));
        LocalDate to = parseDate(Web.param(request, "to"), today);
        if (from.isAfter(to)) {
            LocalDate tmp = from;
            from = to;
            to = tmp;
        }
        java.time.LocalDateTime start = from.atStartOfDay();
        java.time.LocalDateTime end = to.plusDays(1).atStartOfDay();

        Map<String, Object> totals = Db.queryOne(
                "SELECT " +
                        "(SELECT COUNT(*) FROM ad_impression WHERE member_id=? AND event_time>=? AND event_time<?) AS impressions, " +
                        "(SELECT COUNT(*) FROM ad_click WHERE member_id=? AND event_time>=? AND event_time<?) AS clicks, " +
                        "(SELECT COUNT(*) FROM ad_request WHERE member_id=? AND created_at>=? AND created_at<?) AS requests, " +
                        "(SELECT COALESCE(SUM(cost),0) FROM billing_record WHERE member_id=? AND event_time>=? AND event_time<?) AS gross, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM billing_record WHERE member_id=? AND event_time>=? AND event_time<?) AS income, " +
                        "(SELECT COALESCE(SUM(platform_fee),0) FROM billing_record WHERE member_id=? AND event_time>=? AND event_time<?) AS fee",
                memberId, start, end, memberId, start, end, memberId, start, end, memberId, start, end,
                memberId, start, end, memberId, start, end);
        request.setAttribute("totals", totals == null ? new LinkedHashMap<>() : totals);

        List<Map<String, Object>> slotStats = Db.query(
                "SELECT s.id, s.slot_code, s.name, s.format, s.status, " +
                        "COALESCE(i.impressions,0) AS impressions, COALESCE(k.clicks,0) AS clicks, " +
                        "COALESCE(b.gross,0) AS gross, COALESCE(b.income,0) AS income " +
                        "FROM ad_slot s " +
                        "LEFT JOIN (SELECT slot_id, COUNT(*) impressions FROM ad_impression WHERE member_id=? AND event_time>=? AND event_time<? GROUP BY slot_id) i ON i.slot_id=s.id " +
                        "LEFT JOIN (SELECT slot_id, COUNT(*) clicks FROM ad_click WHERE member_id=? AND event_time>=? AND event_time<? GROUP BY slot_id) k ON k.slot_id=s.id " +
                        "LEFT JOIN (SELECT slot_id, COALESCE(SUM(cost),0) gross, COALESCE(SUM(media_income),0) income FROM billing_record WHERE member_id=? AND event_time>=? AND event_time<? GROUP BY slot_id) b ON b.slot_id=s.id " +
                        "WHERE s.member_id=? ORDER BY impressions DESC, s.id ASC",
                memberId, start, end, memberId, start, end, memberId, start, end, memberId);
        request.setAttribute("slotStats", slotStats);

        List<Map<String, Object>> campaignStats = Db.query(
                "SELECT c.id, c.name, c.category, u.merchant_name, u.display_name AS advertiser_name, " +
                        "b.events AS billable_events, b.gross, b.income, COALESCE(i.impressions,0) AS impressions, " +
                        "COALESCE(k.clicks,0) AS clicks " +
                        "FROM (SELECT campaign_id, COUNT(*) events, COALESCE(SUM(cost),0) gross, COALESCE(SUM(media_income),0) income " +
                        "      FROM billing_record WHERE member_id=? AND event_time>=? AND event_time<? GROUP BY campaign_id) b " +
                        "JOIN ad_campaign c ON c.id=b.campaign_id JOIN platform_user u ON u.id=c.advertiser_id " +
                        "LEFT JOIN (SELECT campaign_id, COUNT(*) impressions FROM ad_impression WHERE member_id=? AND event_time>=? AND event_time<? GROUP BY campaign_id) i ON i.campaign_id=c.id " +
                        "LEFT JOIN (SELECT campaign_id, COUNT(*) clicks FROM ad_click WHERE member_id=? AND event_time>=? AND event_time<? GROUP BY campaign_id) k ON k.campaign_id=c.id " +
                        "ORDER BY b.income DESC, b.events DESC",
                memberId, start, end, memberId, start, end, memberId, start, end);
        request.setAttribute("campaignStats", campaignStats);
        request.setAttribute("from", from.toString());
        request.setAttribute("to", to.toString());
        request.setAttribute("activeNav", "reports");
        request.getRequestDispatcher("/WEB-INF/jsp/provider/reports.jsp").forward(request, response);
    }

    private LocalDate parseDate(String value, LocalDate fallback) {
        try {
            return LocalDate.parse(value);
        } catch (Exception e) {
            return fallback;
        }
    }
}
