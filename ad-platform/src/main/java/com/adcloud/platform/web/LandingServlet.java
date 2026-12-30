package com.adcloud.platform.web;

import com.adcloud.platform.db.Db;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.Map;

@WebServlet("")
public class LandingServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        Map<String, Object> stats = new LinkedHashMap<>();
        try {
            Map<String, Object> row = Db.queryOne(
                    "SELECT (SELECT COUNT(*) FROM member WHERE status='ACTIVE') AS members, " +
                            "(SELECT COUNT(*) FROM ad_campaign WHERE status='ACTIVE') AS active_campaigns, " +
                            "(SELECT COUNT(*) FROM ad_campaign WHERE status='PENDING') AS pending_campaigns, " +
                            "(SELECT COUNT(*) FROM ad_slot WHERE status='ENABLED') AS slots, " +
                            "(SELECT COUNT(*) FROM ad_impression) AS impressions, " +
                            "(SELECT COUNT(*) FROM ad_click) AS clicks");
            if (row != null) {
                stats.putAll(row);
            }
        } catch (Exception e) {
            getServletContext().log("首页统计数据读取失败: " + e.getMessage(), e);
        }
        request.setAttribute("stats", stats);
        request.getRequestDispatcher("/WEB-INF/jsp/landing.jsp").forward(request, response);
    }
}
