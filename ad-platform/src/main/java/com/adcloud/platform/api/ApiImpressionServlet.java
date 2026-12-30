package com.adcloud.platform.api;

import com.adcloud.platform.service.BillingService;
import com.google.gson.JsonObject;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;

import java.util.Map;

@WebServlet("/api/v1/ad/impression")
public class ApiImpressionServlet extends ApiServlet {

    @Override
    protected Object handle(JsonObject body, Map<String, Object> member, HttpServletRequest request) throws Exception {
        ApiSupport.requireMemberType(member, "MEDIA");
        String requestId = ApiSupport.requireString(body, "requestId", 64);
        long campaignId = ApiSupport.longValue(body, "campaignId", 0L);
        String eventId = ApiSupport.requireString(body, "eventId", 80);
        long occurredAt = ApiSupport.longValue(body, "occurredAt", 0L);
        if (campaignId <= 0) {
            throw bad("BAD_CAMPAIGN", "缺少广告 ID");
        }
        return BillingService.reportEvent(member, "IMPRESSION", requestId, campaignId, eventId, occurredAt);
    }
}
