package com.adcloud.ecommerce.web;

import com.adcloud.common.config.AppConfig;
import com.adcloud.common.db.Db;
import com.adcloud.common.integration.PlatformClient;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * 商家广告页：展示本地提交记录，并通过平台状态接口刷新审核/投放状态。
 */
@WebServlet("/merchant/ads")
public class MerchantAdsServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        @SuppressWarnings("unchecked")
        Map<String, Object> merchant = (Map<String, Object>) request.getSession().getAttribute("merchant");
        long merchantId = ((Number) merchant.get("id")).longValue();

        List<Map<String, Object>> submissions = Db.query(
                "SELECT s.*, p.name AS product_name, p.image_file, c.name AS category_name " +
                        "FROM ad_submission s LEFT JOIN product p ON p.id=s.product_id " +
                        "LEFT JOIN category c ON c.id=p.category_id WHERE s.merchant_id=? " +
                        "ORDER BY s.updated_at DESC, s.id DESC", merchantId);
        List<Long> ids = new ArrayList<>();
        for (Map<String, Object> s : submissions) {
            if (s.get("platform_campaign_id") != null) {
                ids.add(((Number) s.get("platform_campaign_id")).longValue());
            }
        }
        String syncMessage = null;
        boolean syncFailed = false;
        if (!ids.isEmpty()) {
            PlatformClient.ApiResponse api = PlatformClient.fetchCampaignStatuses(merchantId, ids);
            if (api.ok() && api.data != null && api.data.has("campaigns")) {
                try {
                    JsonArray array = api.data.getAsJsonArray("campaigns");
                    LocalDateTime now = LocalDateTime.now();
                    for (JsonElement el : array) {
                        if (!el.isJsonObject()) {
                            continue;
                        }
                        JsonObject item = el.getAsJsonObject();
                        long campaignId = item.get("campaignId").getAsLong();
                        String status = item.has("status") && !item.get("status").isJsonNull() ? item.get("status").getAsString() : "";
                        String remark = item.has("auditRemark") && !item.get("auditRemark").isJsonNull() ? item.get("auditRemark").getAsString() : null;
                        if (!status.isEmpty()) {
                            Db.update("UPDATE ad_submission SET status=?, audit_remark=?, platform_message=?, updated_at=? " +
                                            "WHERE platform_campaign_id=? AND merchant_id=?",
                                    status, remark, "状态已与广告平台同步", now, campaignId, merchantId);
                        }
                    }
                    syncMessage = "已从广告平台同步最新审核与投放状态";
                } catch (Exception e) {
                    syncFailed = true;
                    syncMessage = "平台状态解析失败，当前显示本地记录";
                    getServletContext().log("同步广告状态失败", e);
                }
            } else {
                syncFailed = true;
                syncMessage = "暂时无法连接广告平台，当前显示上次保存的状态：" + api.messageText();
            }
            submissions = Db.query(
                    "SELECT s.*, p.name AS product_name, p.image_file, c.name AS category_name " +
                            "FROM ad_submission s LEFT JOIN product p ON p.id=s.product_id " +
                            "LEFT JOIN category c ON c.id=p.category_id WHERE s.merchant_id=? " +
                            "ORDER BY s.updated_at DESC, s.id DESC", merchantId);
        }

        List<Map<String, Object>> products = Db.query(
                "SELECT p.*, c.name AS category_name FROM product p JOIN category c ON c.id=p.category_id " +
                        "WHERE p.merchant_id=? AND p.status='ACTIVE' ORDER BY p.id DESC", merchantId);
        request.setAttribute("submissions", submissions);
        request.setAttribute("products", products);
        request.setAttribute("syncMessage", syncMessage);
        request.setAttribute("syncFailed", syncFailed);
        request.setAttribute("platformBase", AppConfig.get("platform.base-url"));
        Object formError = request.getSession().getAttribute("adFormError");
        Object formInput = request.getSession().getAttribute("adFormInput");
        if (formError != null) {
            request.setAttribute("formError", formError);
            request.getSession().removeAttribute("adFormError");
        }
        if (formInput != null) {
            request.setAttribute("formInput", formInput);
            request.getSession().removeAttribute("adFormInput");
        }
        request.setAttribute("pageTitle", "广告投放");
        request.getRequestDispatcher("/WEB-INF/jsp/merchant/ads.jsp").forward(request, response);
    }
}
