package com.adcloud.platform.web.provider;

import com.adcloud.platform.db.Db;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/provider/settlements")
public class ProviderSettlementsServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> user = (Map<String, Object>) request.getSession().getAttribute("loginUser");
        long memberId = ((Number) user.get("member_id")).longValue();
        Map<String, Object> summary = Db.queryOne(
                "SELECT " +
                        "(SELECT COALESCE(SUM(cost),0) FROM billing_record WHERE member_id=?) AS gross, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM billing_record WHERE member_id=?) AS income, " +
                        "(SELECT COALESCE(SUM(platform_fee),0) FROM billing_record WHERE member_id=?) AS platform_fee, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM billing_record WHERE member_id=? AND settlement_id IS NULL) AS unsettled_income, " +
                        "(SELECT COALESCE(SUM(media_income),0) FROM settlement WHERE member_id=?) AS settled_income",
                memberId, memberId, memberId, memberId, memberId);
        List<Map<String, Object>> settlements = Db.query(
                "SELECT * FROM settlement WHERE member_id=? ORDER BY id DESC LIMIT 100", memberId);
        List<Map<String, Object>> records = Db.query(
                "SELECT b.id, b.event_type, b.cost, b.media_income, b.platform_fee, b.event_time, b.created_at, " +
                        "c.name AS campaign_name, s.slot_code, st.settlement_no " +
                        "FROM billing_record b JOIN ad_campaign c ON c.id=b.campaign_id " +
                        "JOIN ad_slot s ON s.id=b.slot_id LEFT JOIN settlement st ON st.id=b.settlement_id " +
                        "WHERE b.member_id=? ORDER BY b.id DESC LIMIT 100", memberId);
        request.setAttribute("summary", summary == null ? new LinkedHashMap<>() : summary);
        request.setAttribute("settlements", settlements);
        request.setAttribute("records", records);
        request.setAttribute("activeNav", "settlements");
        request.getRequestDispatcher("/WEB-INF/jsp/provider/settlements.jsp").forward(request, response);
    }
}
