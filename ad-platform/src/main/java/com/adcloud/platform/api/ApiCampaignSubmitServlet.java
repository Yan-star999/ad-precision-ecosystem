package com.adcloud.platform.api;

import com.adcloud.platform.service.CampaignService;
import com.google.gson.JsonObject;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;

import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.Map;

@WebServlet("/api/v1/campaigns/submit")
public class ApiCampaignSubmitServlet extends ApiServlet {

    @Override
    protected Object handle(JsonObject body, Map<String, Object> member, HttpServletRequest request) throws Exception {
        ApiSupport.requireMemberType(member, "ECOMMERCE");
        long merchantId = ApiSupport.longValue(body, "merchantId", 0L);
        JsonObject creative = ApiSupport.object(body, "creative");
        long campaignId = CampaignService.submitFromEcommerce(member, merchantId,
                ApiSupport.requireString(body, "campaignName", 120),
                ApiSupport.requireString(body, "productId", 64),
                ApiSupport.requireString(body, "productName", 200),
                ApiSupport.requireString(body, "category", 50),
                ApiSupport.requireString(creative, "title", 120),
                ApiSupport.string(creative, "subtitle"),
                ApiSupport.string(creative, "imageUrl"),
                ApiSupport.requireString(creative, "landingUrl", 500),
                ApiSupport.decimalValue(body, "budgetTotal"),
                ApiSupport.requireString(body, "billingModel", 8),
                ApiSupport.decimalValue(body, "bidAmount"));
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("campaignId", campaignId);
        data.put("status", "PENDING");
        return data;
    }
}
