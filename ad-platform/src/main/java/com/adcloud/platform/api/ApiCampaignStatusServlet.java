package com.adcloud.platform.api;

import com.adcloud.platform.service.CampaignService;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/api/v1/campaigns/status")
public class ApiCampaignStatusServlet extends ApiServlet {

    @Override
    protected Object handle(JsonObject body, Map<String, Object> member, HttpServletRequest request) throws Exception {
        ApiSupport.requireMemberType(member, "ECOMMERCE");
        long merchantId = ApiSupport.longValue(body, "merchantId", 0L);
        if (merchantId <= 0) {
            throw bad("BAD_MERCHANT", "缺少商家标识");
        }
        JsonArray idArray = ApiSupport.array(body, "campaignIds");
        if (idArray.size() > 200) {
            throw bad("TOO_MANY_IDS", "一次最多查询 200 个广告");
        }
        List<Long> ids = new ArrayList<>();
        for (JsonElement el : idArray) {
            try {
                ids.add(el.getAsLong());
            } catch (Exception e) {
                throw bad("BAD_CAMPAIGN_IDS", "广告 ID 列表格式错误");
            }
        }
        Map<String, Object> data = new LinkedHashMap<>();
        data.put("campaigns", CampaignService.statusForMerchant(((Number) member.get("id")).longValue(), merchantId, ids));
        return data;
    }
}
