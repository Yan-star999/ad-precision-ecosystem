package com.adcloud.ecommerce.web;

import com.adcloud.common.db.Db;
import com.adcloud.common.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"/merchant", "/merchant/"})
public class MerchantDashboardServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> merchant = (Map<String, Object>) request.getSession().getAttribute("merchant");
        long merchantId = ((Number) merchant.get("id")).longValue();
        List<Map<String, Object>> products = Db.query(
                "SELECT p.*, c.name AS category_name FROM product p JOIN category c ON c.id=p.category_id " +
                        "WHERE p.merchant_id=? ORDER BY p.id DESC", merchantId);
        Map<String, Object> summary = Db.queryOne(
                "SELECT COUNT(*) AS product_count, " +
                        "COALESCE(SUM(status='ACTIVE'),0) AS active_products, " +
                        "COALESCE(SUM(stock),0) AS total_stock " +
                        "FROM product WHERE merchant_id=?", merchantId);
        Map<String, Object> adSummary = Db.queryOne(
                "SELECT COUNT(*) AS ad_count, " +
                        "COALESCE(SUM(status='PENDING'),0) AS pending_ads, " +
                        "COALESCE(SUM(status='ACTIVE'),0) AS active_ads, " +
                        "COALESCE(SUM(status='REJECTED'),0) AS rejected_ads " +
                        "FROM ad_submission WHERE merchant_id=?", merchantId);
        List<Map<String, Object>> recentAds = Db.query(
                "SELECT * FROM ad_submission WHERE merchant_id=? ORDER BY updated_at DESC, id DESC LIMIT 5", merchantId);
        request.setAttribute("products", products);
        request.setAttribute("summary", summary);
        request.setAttribute("adSummary", adSummary);
        request.setAttribute("recentAds", recentAds);
        request.setAttribute("pageTitle", "商家中心");
        request.getRequestDispatcher("/WEB-INF/jsp/merchant/dashboard.jsp").forward(request, response);
    }
}
