package com.adcloud.platform.api;

import com.adcloud.platform.db.Db;
import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 会员站点调用平台开放 API 的统一鉴权。
 *
 * 请求头:
 *   X-Member-Code  会员编码
 *   X-Api-Key      API Key
 *   X-Timestamp    Unix 毫秒时间戳
 *   X-Nonce        一次性随机串
 *   X-Signature    HMAC-SHA256(secret, canonical) 的小写十六进制
 *
 * canonical = METHOD + "\n" + requestURI + "\n" + timestamp + "\n" + nonce + "\n" + sha256Hex(rawBody)
 */
@WebFilter(urlPatterns = "/api/v1/*")
public class ApiAuthFilter implements Filter {

    private static final long MAX_SKEW_MS = 5 * 60 * 1000L;
    private static final int MAX_BODY_BYTES = 1024 * 1024;
    private static final long NONCE_TTL_MS = 10 * 60 * 1000L;
    private static final Map<String, Long> NONCES = new ConcurrentHashMap<>();
    private static volatile long lastCleanup = System.currentTimeMillis();

    @Override
    public void doFilter(ServletRequest servletRequest, ServletResponse servletResponse, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest request = (HttpServletRequest) servletRequest;
        HttpServletResponse response = (HttpServletResponse) servletResponse;

        if (request.getRequestURI().endsWith("/api/v1/health")) {
            chain.doFilter(request, response);
            return;
        }

        try {
            String memberCode = requiredHeader(request, "X-Member-Code");
            String apiKey = requiredHeader(request, "X-Api-Key");
            String timestampHeader = requiredHeader(request, "X-Timestamp");
            String nonce = requiredHeader(request, "X-Nonce");
            String signature = requiredHeader(request, "X-Signature");

            long timestamp;
            try {
                timestamp = Long.parseLong(timestampHeader);
            } catch (Exception e) {
                throw new ApiSupport.ApiException(401, "INVALID_TIMESTAMP", "时间戳格式错误");
            }
            if (Math.abs(System.currentTimeMillis() - timestamp) > MAX_SKEW_MS) {
                throw new ApiSupport.ApiException(401, "TIMESTAMP_EXPIRED", "请求时间戳已过期");
            }
            if (nonce.length() > 80) {
                throw new ApiSupport.ApiException(401, "INVALID_NONCE", "Nonce 过长");
            }

            Map<String, Object> member = Db.queryOne("SELECT * FROM member WHERE member_code = ?", memberCode);
            if (member == null) {
                throw new ApiSupport.ApiException(401, "UNKNOWN_MEMBER", "会员不存在");
            }
            if (!"ACTIVE".equals(member.get("status"))) {
                throw new ApiSupport.ApiException(403, "MEMBER_DISABLED", "会员已被停用");
            }
            if (!MessageDigest.isEqual(apiKey.getBytes(StandardCharsets.UTF_8),
                    String.valueOf(member.get("api_key")).getBytes(StandardCharsets.UTF_8))) {
                throw new ApiSupport.ApiException(401, "BAD_API_KEY", "API Key 无效");
            }

            byte[] body = readBody(request);
            String bodyHash = Hex.encode(MessageDigest.getInstance("SHA-256").digest(body));
            String canonical = request.getMethod() + "\n"
                    + request.getRequestURI() + "\n"
                    + timestampHeader + "\n"
                    + nonce + "\n"
                    + bodyHash;
            String expected = Hex.encode(hmacSha256(String.valueOf(member.get("api_secret")), canonical));
            if (!MessageDigest.isEqual(signature.toLowerCase().getBytes(StandardCharsets.UTF_8),
                    expected.getBytes(StandardCharsets.UTF_8))) {
                throw new ApiSupport.ApiException(401, "BAD_SIGNATURE", "签名校验失败");
            }

            String nonceKey = member.get("id") + ":" + nonce;
            rememberNonce(nonceKey);
            request.setAttribute("apiMember", member);
            chain.doFilter(new HttpServletRequestWithBody(request, body), response);
        } catch (ApiSupport.ApiException e) {
            ApiSupport.error(response, e.getStatus(), e.getCode(), e.getMessage());
        } catch (Exception e) {
            ApiSupport.error(response, 500, "API_AUTH_ERROR", "鉴权处理异常");
        }
    }

    private static String requiredHeader(HttpServletRequest request, String name) throws ApiSupport.ApiException {
        String value = request.getHeader(name);
        if (value == null || value.trim().isEmpty()) {
            throw new ApiSupport.ApiException(401, "MISSING_AUTH_HEADER", "缺少鉴权请求头: " + name);
        }
        return value.trim();
    }

    private static byte[] readBody(HttpServletRequest request) throws IOException, ApiSupport.ApiException {
        if (request.getContentLengthLong() > MAX_BODY_BYTES) {
            throw new ApiSupport.ApiException(413, "BODY_TOO_LARGE", "请求体过大");
        }
        byte[] body = request.getInputStream().readNBytes(MAX_BODY_BYTES + 1);
        if (body.length > MAX_BODY_BYTES) {
            throw new ApiSupport.ApiException(413, "BODY_TOO_LARGE", "请求体过大");
        }
        return body;
    }

    private static void rememberNonce(String key) throws ApiSupport.ApiException {
        long now = System.currentTimeMillis();
        if (now - lastCleanup > NONCE_TTL_MS) {
            NONCES.entrySet().removeIf(e -> now - e.getValue() > NONCE_TTL_MS);
            lastCleanup = now;
        }
        Long previous = NONCES.putIfAbsent(key, now);
        if (previous != null) {
            throw new ApiSupport.ApiException(401, "REPLAY_REQUEST", "检测到重复请求（Nonce 已使用）");
        }
    }

    public static byte[] hmacSha256(String secret, String data) throws Exception {
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        return mac.doFinal(data.getBytes(StandardCharsets.UTF_8));
    }

    public static class Hex {
        public static String encode(byte[] bytes) {
            StringBuilder sb = new StringBuilder(bytes.length * 2);
            for (byte b : bytes) {
                sb.append(String.format("%02x", b));
            }
            return sb.toString();
        }
    }
}
