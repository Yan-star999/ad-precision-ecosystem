<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.net.URLEncoder, java.nio.charset.StandardCharsets, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    List<Map<String, Object>> campaigns = (List<Map<String, Object>>) request.getAttribute("campaigns");
    Map<String, Object> counts = (Map<String, Object>) request.getAttribute("counts");
    String currentStatus = (String) request.getAttribute("status");
    String keyword = (String) request.getAttribute("keyword");
    List<String> statuses = (List<String>) request.getAttribute("statuses");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "广告审核");
    Map<String, String> statusLabels = new LinkedHashMap<>();
    statusLabels.put("ALL", "全部");
    statusLabels.put("PENDING", "待审核");
    statusLabels.put("APPROVED", "待投放");
    statusLabels.put("ACTIVE", "投放中");
    statusLabels.put("PAUSED", "已暂停");
    statusLabels.put("REJECTED", "已驳回");
    statusLabels.put("COMPLETED", "已完成");
    String reason = request.getParameter("reason");
    String keywordEncoded = URLEncoder.encode(keyword == null ? "" : keyword, StandardCharsets.UTF_8);
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Ad Review</div>
                <h1 class="page-title">广告审核</h1>
                <p class="page-sub">检查投放商提交的广告素材、落地页与预算，通过后由投放商启动投放。驳回时请给出明确的修改原因。</p>
            </div>
            <div class="head-actions">
                <span class="tag tag-amber"><%= counts.get("PENDING") %> 条待审核</span>
                <a class="btn btn-ghost" href="<%= ctx %>/admin/interests">兴趣档案</a>
            </div>
        </div>

        <div class="tabs">
            <% for (String s : statuses) { %>
            <a class="tab <%= s.equals(currentStatus) ? "active" : "" %>"
               href="<%= ctx %>/admin/campaigns?status=<%= s %>&q=<%= keywordEncoded %>">
                <%= statusLabels.get(s) %>
                <span class="count"><%= counts.get(s) %></span>
            </a>
            <% } %>
        </div>

        <form class="filter-row" method="get" action="<%= ctx %>/admin/campaigns">
            <input type="hidden" name="status" value="<%= Html.attr(currentStatus) %>">
            <div class="search-box">
                <svg viewBox="0 0 24 24"><circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/></svg>
                <input name="q" value="<%= Html.attr(keyword) %>" placeholder="搜索广告名称、商品或商家…">
            </div>
            <button class="btn btn-ghost" type="submit">筛选</button>
            <% if (keyword != null && !keyword.isEmpty()) { %>
            <a class="btn btn-ghost" href="<%= ctx %>/admin/campaigns?status=<%= Html.attr(currentStatus) %>">清除</a>
            <% } %>
        </form>

        <section class="card">
            <div class="table-wrap">
                <table class="data">
                    <thead>
                    <tr>
                        <th>广告素材</th>
                        <th>商家 / 来源</th>
                        <th>兴趣分类</th>
                        <th>预算与出价</th>
                        <th>提交时间</th>
                        <th>状态</th>
                        <th></th>
                    </tr>
                    </thead>
                    <tbody>
                    <% if (campaigns == null || campaigns.isEmpty()) { %>
                    <tr><td colspan="7"><div class="empty"><b>没有符合条件的广告</b>换一个状态或搜索关键词试试。</div></td></tr>
                    <% } else { for (Map<String, Object> c : campaigns) {
                        String status = String.valueOf(c.get("status"));
                        String badgeClass = switch (status) {
                            case "PENDING" -> "b-pending";
                            case "APPROVED" -> "b-approved";
                            case "ACTIVE" -> "b-active";
                            case "PAUSED" -> "b-paused";
                            case "REJECTED" -> "b-rejected";
                            case "COMPLETED" -> "b-completed";
                            default -> "b-disabled";
                        };
                        String label = statusLabels.getOrDefault(status, status);
                    %>
                    <tr>
                        <td>
                            <div class="table-prod">
                                <div class="hero-thumb" style="width:58px;height:44px;flex-basis:58px">
                                    <% if (c.get("image_url") != null && !String.valueOf(c.get("image_url")).isEmpty()) { %>
                                    <img src="<%= Html.attr(c.get("image_url")) %>" alt="">
                                    <% } %>
                                </div>
                                <div>
                                    <a class="cell-main" href="<%= ctx %>/admin/campaign?id=<%= c.get("id") %>"><%= Html.esc(c.get("title")) %></a>
                                    <span class="cell-sub"><%= Html.esc(c.get("name")) %> · #<%= c.get("id") %></span>
                                </div>
                            </div>
                        </td>
                        <td>
                            <div class="cell-main"><%= Html.esc(c.get("merchant_name")) %></div>
                            <span class="cell-sub"><%= "ECOMMERCE".equals(c.get("source")) ? "电商网站提交" : "投放商在平台创建" %></span>
                        </td>
                        <td><span class="tag tag-blue"><%= Html.esc(c.get("category")) %></span></td>
                        <td>
                            <div class="num"><b>¥<%= Fmt.money(c.get("budget_total")) %></b></div>
                            <span class="cell-sub"><%= Html.esc(c.get("billing_model")) %> · 出价 ¥<%= Fmt.money(c.get("bid_amount")) %></span>
                        </td>
                        <td>
                            <div class="num"><%= Fmt.shortDate(c.get("submitted_at")) %></div>
                            <span class="cell-sub"><%= "ECOMMERCE".equals(c.get("source")) ? "电商站提交" : "平台提交" %></span>
                        </td>
                        <td><span class="badge <%= badgeClass %>"><%= label %></span></td>
                        <td class="nowrap">
                            <a class="btn btn-sm <%= "PENDING".equals(status) ? "btn-primary" : "btn-ghost" %>"
                               href="<%= ctx %>/admin/campaign?id=<%= c.get("id") %>"><%= "PENDING".equals(status) ? "去审核" : "详情" %></a>
                        </td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
