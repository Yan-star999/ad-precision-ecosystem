package com.adcloud.ecommerce.web;

import com.adcloud.common.db.Db;
import com.adcloud.common.util.Web;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 商家商品管理：新增 / 编辑商品。
 */
@WebServlet("/merchant/product")
public class MerchantProductServlet extends HttpServlet {

    private static final List<String> IMAGES = Arrays.asList(
            "phone.svg", "laptop.svg", "headphones.svg", "watch.svg", "skincare.svg",
            "cushion.svg", "cream.svg", "coffee.svg", "coffee-gift.svg", "shoes.svg");

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> merchant = (Map<String, Object>) request.getSession().getAttribute("merchant");
        long merchantId = ((Number) merchant.get("id")).longValue();
        long id = Web.longParam(request, "id", 0L);
        Map<String, Object> product = null;
        if (id > 0) {
            product = Db.queryOne("SELECT * FROM product WHERE id=? AND merchant_id=?", id, merchantId);
            if (product == null) {
                response.sendError(404);
                return;
            }
        }
        renderForm(request, response, product, null);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> merchant = (Map<String, Object>) request.getSession().getAttribute("merchant");
        long merchantId = ((Number) merchant.get("id")).longValue();
        long id = Web.longParam(request, "id", 0L);
        Map<String, Object> existing = id > 0
                ? Db.queryOne("SELECT * FROM product WHERE id=? AND merchant_id=?", id, merchantId) : null;
        String name = Web.param(request, "name");
        String subtitle = Web.param(request, "subtitle");
        long categoryId = Web.longParam(request, "categoryId", 0L);
        BigDecimal price = Web.decimalParam(request, "price");
        int stock = Web.intParam(request, "stock", -1);
        String imageFile = Web.param(request, "imageFile");
        String description = Web.param(request, "description");
        String status = Web.param(request, "status").toUpperCase();
        if (!"ACTIVE".equals(status) && !"OFFLINE".equals(status)) {
            status = "ACTIVE";
        }
        String error = null;
        if (name.isEmpty() || name.length() > 120) {
            error = "商品名称不能为空且不超过 120 字";
        } else if (subtitle.length() > 200) {
            error = "商品卖点不能超过 200 字";
        } else if (Db.queryOne("SELECT id FROM category WHERE id=?", categoryId) == null) {
            error = "请选择商品分类";
        } else if (price == null || price.compareTo(BigDecimal.ZERO) <= 0 || price.compareTo(new BigDecimal("9999999")) > 0) {
            error = "商品价格必须是大于 0 的合理金额";
        } else if (stock < 0 || stock > 10000000) {
            error = "库存必须是非负整数";
        } else if (!IMAGES.contains(imageFile)) {
            error = "请选择一张商品示意图片";
        } else if (description.length() > 2000) {
            error = "商品描述不能超过 2000 字";
        }
        if (error != null) {
            Map<String, Object> form = new LinkedHashMap<>();
            if (existing != null) {
                form.putAll(existing);
            }
            form.put("id", id);
            form.put("name", name);
            form.put("subtitle", subtitle);
            form.put("category_id", categoryId);
            form.put("price", price);
            form.put("stock", stock);
            form.put("image_file", imageFile);
            form.put("description", description);
            form.put("status", status);
            renderForm(request, response, form, error);
            return;
        }
        LocalDateTime now = LocalDateTime.now();
        if (existing == null) {
            Db.insert("INSERT INTO product (merchant_id, category_id, name, subtitle, description, price, image_file, stock, " +
                            "sales, status, created_at, updated_at) VALUES (?,?,?,?,?,?,?,?,0,?,?,?)",
                    merchantId, categoryId, name, subtitle, description, price.setScale(2, RoundingMode.HALF_UP),
                    imageFile, stock, status, now, now);
            Web.flash(request, "success", "商品已创建并同步到商城");
        } else {
            Db.update("UPDATE product SET category_id=?, name=?, subtitle=?, description=?, price=?, image_file=?, stock=?, " +
                            "status=?, updated_at=? WHERE id=? AND merchant_id=?",
                    categoryId, name, subtitle, description, price.setScale(2, RoundingMode.HALF_UP), imageFile, stock,
                    status, now, id, merchantId);
            Web.flash(request, "success", "商品信息已更新");
        }
        response.sendRedirect(request.getContextPath() + "/merchant");
    }

    private void renderForm(HttpServletRequest request, HttpServletResponse response, Map<String, Object> product,
                            String error) throws ServletException, IOException {
        request.setAttribute("product", product);
        request.setAttribute("categories", Db.query("SELECT * FROM category ORDER BY sort_order"));
        request.setAttribute("images", IMAGES);
        request.setAttribute("formError", error);
        request.setAttribute("pageTitle", product == null || product.get("id") == null || ((Number) product.get("id")).longValue() == 0
                ? "新增商品" : "编辑商品");
        request.getRequestDispatcher("/WEB-INF/jsp/merchant/product-form.jsp").forward(request, response);
    }
}
