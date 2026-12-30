package com.adcloud.ecommerce.web;

import com.adcloud.common.db.Db;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.List;
import java.util.Map;

@WebServlet("/footprints")
public class FootprintsServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String userKey = (String) request.getAttribute("visitorKey");
        List<Map<String, Object>> logs = Db.query(
                "SELECT * FROM behavior_log WHERE user_key=? ORDER BY created_at DESC, id DESC LIMIT 100", userKey);
        Map<String, Object> summary = Db.queryOne(
                "SELECT COUNT(*) AS total, SUM(report_status='SUCCESS') AS success, SUM(report_status='FAILED') AS failed " +
                        "FROM behavior_log WHERE user_key=?", userKey);
        request.setAttribute("logs", logs);
        request.setAttribute("summary", summary);
        request.setAttribute("pageTitle", "我的浏览足迹");
        request.getRequestDispatcher("/WEB-INF/jsp/footprints.jsp").forward(request, response);
    }
}
