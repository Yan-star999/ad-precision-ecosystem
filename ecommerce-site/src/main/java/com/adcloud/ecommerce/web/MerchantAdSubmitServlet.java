package com.adcloud.ecommerce.web;

import com.adcloud.common.db.Db;
import com.adcloud.common.integration.PlatformClient;
import com.adcloud.common.util.Web;
import com.google.gson.JsonObject;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * 商家创建广告并提交广告平台审核：本地不直接写平台数据库，而是调用签名 API。
 */
@WebServlet("/merchant/ads/submit")
public class MerchantAdSubmitServlet extends HttpServlet {

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> merchant = (Map<String, Object>) request.getSession().getAttribute("merchant");
        long merchantId = ((Number) merchant.get("id")).longValue();
        long productId = Web.longParam(request, "productId", 0L);
        String campaignName = Web.param(request, "campaignName");
        String title = Web.param(request, "creativeTitle");
        String subtitle = Web.param(request, "creativeSubtitle");
        String budgetRaw = Web.param(request, "budgetTotal");
        String model = Web.param(request, "billingModel").toUpperCase();
        String bidRaw = Web.param(request, "bidAmount");
        Map<String, Object> input = new LinkedHashMap<>();
        input.put("productId", productId);
        input.put("campaignName", campaignName);
        input.put("creativeTitle", title);
        input.put("creativeSubtitle", subtitle);
        input.put("budgetTotal", budgetRaw);
        input.put("billingModel", model);
        input.put("bidAmount", bidRaw);

        String error = null;
        Map<String, Object> product = Db.queryOne(
                "SELECT p.*, c.name AS category_name FROM product p JOIN category c ON c.id=p.category_id " +
                        "WHERE p.id=? AND p.merchant_id=? AND p.status='ACTIVE'", productId, merchantId);
        BigDecimal budget = Web.decimalParam(request, "budgetTotal");
        BigDecimal bid = Web.decimalParam(request, "bidAmount");
        if (product == null) {
            error = "请选择一个属于自己的在售商品";
        } else if (campaignName.isEmpty() || campaignName.length() > 120) {
            error = "广告名称不能为空且不超过 120 字";
        } else if (title.isEmpty() || title.length() > 120) {
            error = "创意标题不能为空且不超过 120 字";
        } else if (subtitle.length() > 255) {
            error = "创意副标题不能超过 255 字";
        } else if (budget == null || budget.compareTo(BigDecimal.ZERO) <= 0 || budget.compareTo(new BigDecimal("100000000")) > 0) {
            error = "预算必须是大于 0 且不超过 1 亿元的金额";
        } else if (!"CPM".equals(model) && !"CPC".equals(model)) {
            error = "请选择 CPM 或 CPC 计费模式";
        } else if (bid == null || bid.compareTo(BigDecimal.ZERO) <= 0 || bid.compareTo(new BigDecimal("100000")) > 0) {
            error = "出价必须是大于 0 的合理金额";
        }
        if (error != null) {
            fail(request, response, error, input);
            return;
        }
        budget = budget.setScale(4, RoundingMode.HALF_UP);
        bid = bid.setScale(4, RoundingMode.HALF_UP);
        String ctx = request.getContextPath();
        String imageUrl = ctx + "/assets/img/products/" + product.get("image_file");
        String landingUrl = ctx + "/product?id=" + productId;

        PlatformClient.ApiResponse api = PlatformClient.submitCampaign(merchantId, campaignName,
                String.valueOf(product.get("id")), String.valueOf(product.get("name")),
                String.valueOf(product.get("category_name")), title, subtitle, imageUrl, landingUrl, budget, model, bid);
        if (!api.ok()) {
            fail(request, response, api.messageText(), input);
            return;
        }
        long platformCampaignId;
        try {
            JsonObject data = api.data;
            platformCampaignId = data.get("campaignId").getAsLong();
        } catch (Exception e) {
            fail(request, response, "广告平台返回数据异常，未能取得广告编号", input);
            return;
        }
        LocalDateTime now = LocalDateTime.now();
        try {
            Db.insert("INSERT INTO ad_submission (merchant_id, product_id, platform_campaign_id, campaign_name, " +
                            "creative_title, creative_subtitle, budget_total, billing_model, bid_amount, status, platform_message, " +
                            "created_at, updated_at) VALUES (?,?,?,?,?,?,?,?,?,'PENDING',?,?,?)",
                    merchantId, productId, platformCampaignId, campaignName, title, subtitle, budget, model, bid,
                    "已提交广告平台，等待平台管理员审核", now, now);
        } catch (Exception e) {
            getServletContext().log("本地保存广告提交记录失败（平台已创建广告 #" + platformCampaignId + "）", e);
            request.getSession().setAttribute("flashType", "warning");
            request.getSession().setAttribute("flash", "广告已提交平台（编号 #" + platformCampaignId + "），但本地记录保存失败，请到广告平台查看");
            response.sendRedirect(ctx + "/merchant/ads");
            return;
        }
        request.getSession().removeAttribute("adFormInput");
        request.getSession().removeAttribute("adFormError");
        Web.flash(request, "success", "广告已提交平台审核（平台编号 #" + platformCampaignId + "）。你可以在右侧广告列表中查看审核状态。");
        response.sendRedirect(ctx + "/merchant/ads");
    }

    private void fail(HttpServletRequest request, HttpServletResponse response, String message,
                      Map<String, Object> input) throws IOException {
        request.getSession().setAttribute("adFormError", message);
        request.getSession().setAttribute("adFormInput", input);
        response.sendRedirect(request.getContextPath() + "/merchant/ads#new-ad");
    }
}
