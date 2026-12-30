<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.net.URLEncoder, java.nio.charset.StandardCharsets, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    List<Map<String, Object>> campaigns = (List<Map<String, Object>>) request.getAttribute("campaigns");
    Map<String, Object> counts = (Map<String, Object>) request.getAttribute("counts");
    String currentStatus = (String) request.getAttribute("status");
    String keyword = (String) request.getAttribute("keyword");
    List<String> statuses = (List<String>) request.getAttribute("statuses");
    Map<String, Object> user = (Map<String, Object>) session.getAttribute("loginUser");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "我的广告");
    Map<String, String> statusLabels = new LinkedHashMap<>();
    statusLabels.put("ALL", "全部");
    statusLabels.put("PENDING", "待审核");
    statusLabels.put("APPROVED", "待投放");
    statusLabels.put("ACTIVE", "投放中");
    statusLabels.put("PAUSED", "已暂停");
    statusLabels.put("REJECTED", "已驳回");
    statusLabels.put("COMPLETED", "已完成");
    String keywordEncoded = URLEncoder.encode(keyword == null ? "" : keyword, StandardCharsets.UTF_8);
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/advertiser-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">My Campaigns</div>
                <h1 class="page-title">我的广告</h1>
                <p class="page-sub"><%= Html.esc(user.get("merchant_name")) %> 的全部广告。这里既包含电商网站提交的广告，也包含你在平台直接创建的广告。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-primary" href="<%= ctx %>/advertiser/campaign/new">＋ 新建广告</a>
            </div>
        </div>

        <div class="tabs">
            <% for (String s : statuses) { %>
            <a class="tab <%= s.equals(currentStatus) ? "active" : "" %>"
               href="<%= ctx %>/advertiser/campaigns?status=<%= s %>&q=<%= keywordEncoded %>">
                <%= statusLabels.get(s) %>
                <span class="count"><%= counts.get(s) %></span>
            </a>
            <% } %>
        </div>

        <form class="filter-row" method="get" action="<%= ctx %>/advertiser/campaigns">
            <input type="hidden" name="status" value="<%= Html.attr(currentStatus) %>">
            <div class="search-box">
                <svg viewBox="0 0 24 24"><circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/></svg>
                <input name="q" value="<%= Html.attr(keyword) %>" placeholder="搜索广告名称、商品或创意标题…">
            </div>
            <button class="btn btn-ghost" type="submit">筛选</button>
            <% if (keyword != null && !keyword.isEmpty()) { %>
            <a class="btn btn-ghost" href="<%= ctx %>/advertiser/campaigns?status=<%= Html.attr(currentStatus) %>">清除</a>
            <% } %>
        </form>

        <section class="card">
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>广告</th><th>兴趣分类</th><th>状态</th><th>预算使用</th><th>曝光</th><th>点击</th><th>消耗</th><th></th></tr></thead>
                    <tbody>
                    <% if (campaigns == null || campaigns.isEmpty()) { %>
                    <tr><td colspan="8"><div class="empty"><b>没有符合条件的广告</b>可以调整筛选条件，或者创建一条新广告。</div></td></tr>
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
                        String label = switch (status) {
                            case "PENDING" -> "待审核";
                            case "APPROVED" -> "待投放";
                            case "ACTIVE" -> "投放中";
                            case "PAUSED" -> "已暂停";
                            case "REJECTED" -> "已驳回";
                            case "COMPLETED" -> "已完成";
                            default -> status;
                        };
                        java.math.BigDecimal t = (java.math.BigDecimal) c.get("budget_total");
                        java.math.BigDecimal s = (java.math.BigDecimal) c.get("budget_spent");
                        int pct = t != null && s != null && t.compareTo(java.math.BigDecimal.ZERO) > 0
                                ? Math.min(100, s.multiply(new java.math.BigDecimal("100")).divide(t, 0, java.math.RoundingMode.HALF_UP).intValue()) : 0;
                    %>
                    <tr>
                        <td>
                            <div class="table-prod">
                                <div class="hero-thumb" style="width:58px;height:44px;flex-basis:58px">
                                    <% if (c.get("image_url") != null && !String.valueOf(c.get("image_url")).isEmpty()) { %><img src="<%= Html.attr(c.get("image_url")) %>" alt=""><% } %>
                                </div>
                                <div>
                                    <a class="cell-main" href="<%= ctx %>/advertiser/campaign?id=<%= c.get("id") %>"><%= Html.esc(c.get("title")) %></a>
                                    <span class="cell-sub"><%= Html.esc(c.get("name")) %> · <%= Html.esc(c.get("billing_model")) %> 出价 ¥<%= Fmt.money(c.get("bid_amount")) %></span>
                                </div>
                            </div>
                        </td>
                        <td><span class="tag tag-blue"><%= Html.esc(c.get("category")) %></span></td>
                        <td><span class="badge <%= badgeClass %>"><%= label %></span></td>
                        <td class="budget-cell">
                            <div class="budget-meta"><span><%= pct %>%</span><b>¥<%= Fmt.money(s) %> / ¥<%= Fmt.money(t) %></b></div>
                            <div class="progress"><i style="width:<%= pct %>%"></i></div>
                        </td>
                        <td class="num"><%= Fmt.integer(c.get("impressions")) %></td>
                        <td class="num"><%= Fmt.integer(c.get("clicks")) %></td>
                        <td class="num strong">¥<%= Fmt.money(c.get("spend")) %></td>
                        <td class="nowrap">
                            <a class="btn btn-sm <%= "APPROVED".equals(status) ? "btn-primary" : "btn-ghost" %>" href="<%= ctx %>/advertiser/campaign?id=<%= c.get("id") %>"><%= "APPROVED".equals(status) ? "去投放" : "详情" %></a>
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
