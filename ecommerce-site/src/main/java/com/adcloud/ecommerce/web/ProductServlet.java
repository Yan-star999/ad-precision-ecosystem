package com.adcloud.ecommerce.web;

import com.adcloud.common.db.Db;
import com.adcloud.common.integration.PlatformClient;
import com.adcloud.common.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * 商品详情页。用户每次打开商品都会立即调用广告平台行为接口，
 * 并在这里的本地 behavior_log 中记录上报结果，供“我的足迹”展示。
 */
@WebServlet("/product")
public class ProductServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        long id = Web.longParam(request, "id", 0L);
        Map<String, Object> product = Db.queryOne(
                "SELECT p.*, c.name AS category_name, m.shop_name, m.brand_color, m.tagline AS shop_tagline, " +
                        "m.description AS shop_description FROM product p " +
                        "JOIN category c ON c.id=p.category_id JOIN merchant m ON m.id=p.merchant_id " +
                        "WHERE p.id=? AND p.status='ACTIVE'", id);
        if (product == null) {
            response.sendError(404, "商品不存在或已下架");
            return;
        }

        String userKey = (String) request.getAttribute("visitorKey");
        @SuppressWarnings("unchecked")
        Map<String, Object> shopper = (Map<String, Object>) request.getAttribute("currentShopper");
        Long shopperId = shopper == null ? null : ((Number) shopper.get("id")).longValue();
        String eventId = "ec-" + UUID.randomUUID();
        long occurredAt = System.currentTimeMillis();
        PlatformClient.ApiResponse api = PlatformClient.reportBehavior(eventId, userKey,
                String.valueOf(product.get("id")), String.valueOf(product.get("name")),
                String.valueOf(product.get("category_name")), "VIEW", occurredAt);
        String message = api.success ? "浏览行为已实时同步到广告平台（" + api.messageText() + "）" : api.messageText();
        try {
            Db.update("INSERT INTO behavior_log (event_id, user_key, shopper_id, product_id, product_name, category_name, " +
                            "event_type, report_status, response_message, created_at) VALUES (?,?,?,?,?,?,?,?,?,?)",
                    eventId, userKey, shopperId, product.get("id"), product.get("name"), product.get("category_name"),
                    "VIEW", api.success ? "SUCCESS" : "FAILED", message, LocalDateTime.now());
        } catch (Exception e) {
            getServletContext().log("保存本地浏览记录失败: " + e.getMessage(), e);
        }
        request.setAttribute("reportSuccess", api.success);
        request.setAttribute("reportMessage", message);

        List<Map<String, Object>> related = Db.query(
                "SELECT p.*, c.name AS category_name, m.shop_name FROM product p " +
                        "JOIN category c ON c.id=p.category_id JOIN merchant m ON m.id=p.merchant_id " +
                        "WHERE p.status='ACTIVE' AND p.category_id=? AND p.id<>? ORDER BY p.sales DESC LIMIT 4",
                product.get("category_id"), id);
        request.setAttribute("product", product);
        request.setAttribute("related", related);
        request.setAttribute("pageTitle", product.get("name"));
        request.getRequestDispatcher("/WEB-INF/jsp/product.jsp").forward(request, response);
    }
}
