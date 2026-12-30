package com.adcloud.platform.api;

import com.adcloud.platform.service.AdServeService;
import com.google.gson.JsonObject;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;

import java.util.Map;

@WebServlet("/api/v1/ad/serve")
public class ApiAdServeServlet extends ApiServlet {

    @Override
    protected Object handle(JsonObject body, Map<String, Object> member, HttpServletRequest request) throws Exception {
        ApiSupport.requireMemberType(member, "MEDIA");
        String userKey = ApiSupport.requireUserKey(body);
        String slotCode = ApiSupport.requireString(body, "slotCode", 64);
        int count = (int) ApiSupport.longValue(body, "count", 1L);
        String context = ApiSupport.string(body, "context");
        return AdServeService.serve(member, userKey, slotCode, count, context,
                request.getRemoteAddr(), request.getHeader("User-Agent"));
    }
}
