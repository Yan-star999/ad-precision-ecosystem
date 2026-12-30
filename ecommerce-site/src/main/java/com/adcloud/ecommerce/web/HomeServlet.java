package com.adcloud.ecommerce.web;

import com.adcloud.common.db.Db;
import com.adcloud.common.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@WebServlet(urlPatterns = {"", "/home"})
public class HomeServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String keyword = Web.param(request, "q");
        long categoryId = Web.longParam(request, "category", 0L);
        List<Map<String, Object>> categories = Db.query("SELECT * FROM category ORDER BY sort_order ASC, id ASC");
        request.setAttribute("categories", categories);

        StringBuilder sql = new StringBuilder(
                "SELECT p.*, c.name AS category_name, m.shop_name, m.brand_color, m.tagline AS shop_tagline " +
                        "FROM product p JOIN category c ON c.id=p.category_id JOIN merchant m ON m.id=p.merchant_id " +
                        "WHERE p.status='ACTIVE' ");
        List<Object> params = new ArrayList<>();
        if (categoryId > 0) {
            sql.append("AND p.category_id = ? ");
            params.add(categoryId);
        }
        if (!keyword.isEmpty()) {
            sql.append("AND (p.name LIKE ? OR p.subtitle LIKE ? OR c.name LIKE ?) ");
            String like = "%" + keyword + "%";
            params.add(like);
            params.add(like);
            params.add(like);
        }
        sql.append("ORDER BY p.sales DESC, p.id ASC");
        List<Map<String, Object>> products = Db.query(sql.toString(), params.toArray());
        request.setAttribute("products", products);
        request.setAttribute("keyword", keyword);
        request.setAttribute("selectedCategory", categoryId);
        request.setAttribute("pageTitle", categoryId > 0 ? "分类精选" : "首页");
        request.getRequestDispatcher("/WEB-INF/jsp/home.jsp").forward(request, response);
    }
}
