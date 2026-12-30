package com.adcloud.platform.api;

import com.google.gson.JsonObject;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.util.Map;

/**
 * 开放 API Servlet 基类，统一捕获业务异常并输出 JSON。
 */
public abstract class ApiServlet extends HttpServlet {

    @Override
    protected final void doPost(HttpServletRequest request, HttpServletResponse response) {
        try {
            @SuppressWarnings("unchecked")
            Map<String, Object> member = (Map<String, Object>) request.getAttribute("apiMember");
            JsonObject body = ApiSupport.body(request);
            Object data = handle(body, member, request);
            ApiSupport.success(response, data);
        } catch (ApiSupport.ApiException e) {
            safeError(response, e.getStatus(), e.getCode(), e.getMessage());
        } catch (Exception e) {
            getServletContext().log("开放 API 处理异常: " + e.getMessage(), e);
            safeError(response, 500, "INTERNAL_ERROR", "服务器内部错误");
        }
    }

    protected abstract Object handle(JsonObject body, Map<String, Object> member, HttpServletRequest request)
            throws Exception;

    protected ApiSupport.ApiException bad(String code, String message) {
        return new ApiSupport.ApiException(400, code, message);
    }

    private void safeError(HttpServletResponse response, int status, String code, String message) {
        try {
            ApiSupport.error(response, status, code, message);
        } catch (Exception ignored) {
            // 响应已提交时无法再写错误体
        }
    }
}
