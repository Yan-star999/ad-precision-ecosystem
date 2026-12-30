package com.adcloud.platform.api;

import com.adcloud.platform.db.Db;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.Map;

@WebServlet("/api/v1/health")
public class ApiHealthServlet extends HttpServlet {

    @Override
    protected void service(HttpServletRequest request, HttpServletResponse response) throws IOException {
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("service", "ad-platform");
        try {
            Db.queryOne("SELECT 1 AS ok");
            data.put("database", "UP");
            data.put("time", java.time.LocalDateTime.now().toString());
            ApiSupport.success(response, data);
        } catch (Exception e) {
            data.put("database", "DOWN");
            response.setStatus(503);
            response.setCharacterEncoding("UTF-8");
            response.setContentType("application/json;charset=UTF-8");
            response.getWriter().write("{\"success\":false,\"code\":\"DB_DOWN\",\"message\":\"数据库不可用\",\"data\":null}");
        }
    }
}
