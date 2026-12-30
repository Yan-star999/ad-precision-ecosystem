package com.adcloud.platform.web.admin;

import com.adcloud.platform.db.Db;
import com.adcloud.platform.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@WebServlet("/admin/settlements")
public class AdminSettlementServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        List<Map<String, Object>> memberBalances = Db.query(
                "SELECT m.id, m.name, m.member_code, m.domain, m.revenue_share, " +
                        "COUNT(b.id) AS event_count, " +
                        "COALESCE(SUM(CASE WHEN b.event_type='IMPRESSION' THEN 1 ELSE 0 END),0) AS impressions, " +
                        "COALESCE(SUM(CASE WHEN b.event_type='CLICK' THEN 1 ELSE 0 END),0) AS clicks, " +
                        "COALESCE(SUM(b.cost),0) AS gross, " +
                        "COALESCE(SUM(b.media_income),0) AS media_income, " +
                        "COALESCE(SUM(b.platform_fee),0) AS platform_fee, " +
                        "MIN(b.event_time) AS first_event, MAX(b.event_time) AS last_event " +
                        "FROM member m LEFT JOIN billing_record b ON b.member_id=m.id AND b.settlement_id IS NULL " +
                        "WHERE m.type='MEDIA' GROUP BY m.id, m.name, m.member_code, m.domain, m.revenue_share ORDER BY m.id");
        List<Map<String, Object>> settlements = Db.query(
                "SELECT s.*, m.name AS member_name FROM settlement s JOIN member m ON m.id=s.member_id " +
                        "ORDER BY s.id DESC LIMIT 100");
        List<Map<String, Object>> recentBilling = Db.query(
                "SELECT b.id, b.event_type, b.cost, b.media_income, b.platform_fee, b.event_time, b.settlement_id, " +
                        "b.created_at, c.name AS campaign_name, m.name AS media_name, sl.slot_code " +
                        "FROM billing_record b JOIN ad_campaign c ON c.id=b.campaign_id " +
                        "JOIN member m ON m.id=b.member_id JOIN ad_slot sl ON sl.id=b.slot_id " +
                        "ORDER BY b.id DESC LIMIT 50");
        request.setAttribute("memberBalances", memberBalances);
        request.setAttribute("settlements", settlements);
        request.setAttribute("recentBilling", recentBilling);
        request.setAttribute("activeNav", "settlements");
        request.getRequestDispatcher("/WEB-INF/jsp/admin/settlements.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws IOException {
        long memberId = Web.longParam(request, "memberId", 0);
        if (memberId <= 0) {
            response.sendError(400);
            return;
        }
        Map<String, Object> member = Db.queryOne("SELECT * FROM member WHERE id=? AND type='MEDIA'", memberId);
        if (member == null) {
            Web.flash(request, "error", "媒体会员不存在");
            response.sendRedirect(request.getContextPath() + "/admin/settlements");
            return;
        }
        try (Connection conn = Db.open()) {
            conn.setAutoCommit(false);
            try {
                long impressions = 0;
                long clicks = 0;
                long events = 0;
                BigDecimal gross = BigDecimal.ZERO;
                BigDecimal income = BigDecimal.ZERO;
                BigDecimal fee = BigDecimal.ZERO;
                LocalDateTime first = null;
                LocalDateTime last = null;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT event_type, cost, media_income, platform_fee, event_time FROM billing_record " +
                                "WHERE member_id=? AND settlement_id IS NULL FOR UPDATE")) {
                    ps.setLong(1, memberId);
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            events++;
                            String eventType = rs.getString("event_type");
                            if ("IMPRESSION".equals(eventType)) {
                                impressions++;
                            } else if ("CLICK".equals(eventType)) {
                                clicks++;
                            }
                            gross = gross.add(rs.getBigDecimal("cost"));
                            income = income.add(rs.getBigDecimal("media_income"));
                            fee = fee.add(rs.getBigDecimal("platform_fee"));
                            LocalDateTime ldt = rs.getTimestamp("event_time").toLocalDateTime();
                            if (first == null || ldt.isBefore(first)) {
                                first = ldt;
                            }
                            if (last == null || ldt.isAfter(last)) {
                                last = ldt;
                            }
                        }
                    }
                }
                if (events == 0) {
                    conn.rollback();
                    Web.flash(request, "warning", "该媒体当前没有待结算的曝光或点击");
                    response.sendRedirect(request.getContextPath() + "/admin/settlements");
                    return;
                }
                String settlementNo = "ST" + LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmss"))
                        + "-" + memberId + "-" + UUID.randomUUID().toString().substring(0, 4).toUpperCase();
                long settlementId;
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO settlement (settlement_no, member_id, impression_count, click_count, gross_amount, " +
                                "media_income, platform_fee, period_start, period_end, status, created_at, paid_at) " +
                                "VALUES (?,?,?,?,?,?,?,?,?,'SETTLED',NOW(),NOW())",
                        Statement.RETURN_GENERATED_KEYS)) {
                    ps.setString(1, settlementNo);
                    ps.setLong(2, memberId);
                    ps.setLong(3, impressions);
                    ps.setLong(4, clicks);
                    ps.setBigDecimal(5, gross);
                    ps.setBigDecimal(6, income);
                    ps.setBigDecimal(7, fee);
                    ps.setObject(8, first);
                    ps.setObject(9, last);
                    ps.executeUpdate();
                    try (ResultSet rs = ps.getGeneratedKeys()) {
                        rs.next();
                        settlementId = rs.getLong(1);
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE billing_record SET settlement_id=? WHERE member_id=? AND settlement_id IS NULL")) {
                    ps.setLong(1, settlementId);
                    ps.setLong(2, memberId);
                    int updated = ps.executeUpdate();
                    if (updated != events) {
                        throw new IllegalStateException("结算记录数量发生变化，请重试");
                    }
                }
                conn.commit();
                Web.flash(request, "success", "已为「" + member.get("name") + "」生成结算单 " + settlementNo
                        + "，结算 " + impressions + " 次曝光、" + clicks + " 次点击，媒体应得 ¥" + income.setScale(2, java.math.RoundingMode.HALF_UP));
            } catch (Exception e) {
                conn.rollback();
                throw e;
            }
        } catch (Exception e) {
            getServletContext().log("生成结算单失败", e);
            Web.flash(request, "error", "生成结算单失败，请稍后重试");
        }
        response.sendRedirect(request.getContextPath() + "/admin/settlements");
    }
}
