package com.adcloud.platform.api;

import com.adcloud.platform.service.InterestService;
import com.google.gson.JsonObject;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;

import java.util.Map;

@WebServlet("/api/v1/behavior")
public class ApiBehaviorServlet extends ApiServlet {

    @Override
    protected Object handle(JsonObject body, Map<String, Object> member, HttpServletRequest request) throws Exception {
        ApiSupport.requireMemberType(member, "ECOMMERCE");
        String eventId = ApiSupport.requireString(body, "eventId", 80);
        String userKey = ApiSupport.requireUserKey(body);
        String productId = ApiSupport.requireString(body, "productId", 64);
        String productName = ApiSupport.requireString(body, "productName", 200);
        String category = ApiSupport.requireString(body, "category", 50);
        String eventType = ApiSupport.requireString(body, "eventType", 20).toUpperCase();
        if (!InterestService.isEventType(eventType)) {
            throw bad("BAD_EVENT_TYPE", "不支持的行为类型");
        }
        long occurredAt = ApiSupport.longValue(body, "occurredAt", 0L);
        return InterestService.recordBehavior(((Number) member.get("id")).longValue(), eventId, userKey, productId,
                productName, category, eventType, occurredAt);
    }
}
