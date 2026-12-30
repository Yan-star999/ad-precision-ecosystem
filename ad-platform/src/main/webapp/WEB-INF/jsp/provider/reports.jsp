<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> totals = (Map<String, Object>) request.getAttribute("totals");
    List<Map<String, Object>> slotStats = (List<Map<String, Object>>) request.getAttribute("slotStats");
    List<Map<String, Object>> campaignStats = (List<Map<String, Object>>) request.getAttribute("campaignStats");
    String from = (String) request.getAttribute("from");
    String to = (String) request.getAttribute("to");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "数据报表");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/provider-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Media Reports</div>
                <h1 class="page-title">数据报表</h1>
                <p class="page-sub">按事件发生时间统计本媒体会员名下的曝光、点击、广告流水与媒体分成。只展示属于当前会员的广告位与流量。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-ghost" href="<%= ctx %>/provider/settlements">查看结算账单</a>
            </div>
        </div>

        <form class="filter-row" method="get" action="<%= ctx %>/provider/reports">
            <div class="field">
                <label for="from">开始日期</label>
                <input class="input" id="from" type="date" name="from" value="<%= Html.attr(from) %>">
            </div>
            <div class="field">
                <label for="to">结束日期</label>
                <input class="input" id="to" type="date" name="to" value="<%= Html.attr(to) %>">
            </div>
            <button class="btn btn-primary" type="submit">查询</button>
            <a class="btn btn-ghost" href="<%= ctx %>/provider/reports">最近 30 天</a>
            <span class="hint">结束日期当天包含在统计范围内。</span>
        </form>

        <div class="stats">
            <div class="stat">
                <div class="stat-label"><i>曝</i> 曝光量</div>
                <div class="stat-value"><%= Fmt.integer(totals.get("impressions")) %></div>
                <div class="stat-note">统计区间 <%= Html.esc(from) %> ~ <%= Html.esc(to) %></div>
            </div>
            <div class="stat teal">
                <div class="stat-label"><i>点</i> 点击量 / CTR</div>
                <div class="stat-value"><%= Fmt.integer(totals.get("clicks")) %> <span style="font-size:14px;color:#94a3b8;font-weight:500">/ <%= Fmt.ctr(totals.get("clicks"), totals.get("impressions")) %></span></div>
                <div class="stat-note">广告请求 <%= Fmt.integer(totals.get("requests")) %> 次</div>
            </div>
            <div class="stat purple">
                <div class="stat-label"><i>¥</i> 广告流水</div>
                <div class="stat-value">¥<%= Fmt.money(totals.get("gross")) %></div>
                <div class="stat-note">广告主在统计区间内的消耗</div>
            </div>
            <div class="stat amber">
                <div class="stat-label"><i>媒</i> 媒体应得 / 平台服务费</div>
                <div class="stat-value">¥<%= Fmt.money(totals.get("income")) %></div>
                <div class="stat-note">平台服务费 ¥<%= Fmt.money(totals.get("fee")) %></div>
            </div>
        </div>

        <section class="card">
            <div class="card-head">
                <div>
                    <h2 class="card-title">按广告位统计</h2>
                    <p class="card-sub">所有属于本媒体的广告位都会列出，没有数据时显示为 0</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>广告位</th><th>类型</th><th>曝光</th><th>点击</th><th>CTR</th><th>广告流水</th><th>媒体应得</th></tr></thead>
                    <tbody>
                    <% if (slotStats == null || slotStats.isEmpty()) { %>
                    <tr><td colspan="7"><div class="empty"><b>还没有广告位</b></div></td></tr>
                    <% } else { for (Map<String, Object> s : slotStats) { %>
                    <tr>
                        <td>
                            <div class="cell-main"><%= Html.esc(s.get("name")) %></div>
                            <span class="cell-sub mono"><%= Html.esc(s.get("slot_code")) %></span>
                        </td>
                        <td><span class="tag tag-purple"><%= Html.esc(s.get("format")) %></span></td>
                        <td class="num"><%= Fmt.integer(s.get("impressions")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("clicks")) %></td>
                        <td class="num"><%= Fmt.ctr(s.get("clicks"), s.get("impressions")) %></td>
                        <td class="num">¥<%= Fmt.money(s.get("gross")) %></td>
                        <td class="num strong">¥<%= Fmt.money(s.get("income")) %></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">按广告统计</h2>
                    <p class="card-sub">统计区间内在本媒体产生过曝光、点击或计费流水的广告</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>广告</th><th>商家</th><th>分类</th><th>曝光</th><th>点击</th><th>CTR</th><th>广告流水</th><th>媒体应得</th></tr></thead>
                    <tbody>
                    <% if (campaignStats == null || campaignStats.isEmpty()) { %>
                    <tr><td colspan="8"><div class="empty"><b>该区间内没有广告在本媒体投放</b>可以让用户在电商网站浏览商品后，打开媒体站点查看精准广告。</div></td></tr>
                    <% } else { for (Map<String, Object> c : campaignStats) { %>
                    <tr>
                        <td>
                            <div class="cell-main"><%= Html.esc(c.get("name")) %></div>
                            <span class="cell-sub">#<%= c.get("id") %> · <%= Html.esc(c.get("advertiser_name")) %></span>
                        </td>
                        <td><%= Html.esc(c.get("merchant_name")) %></td>
                        <td><span class="tag tag-blue"><%= Html.esc(c.get("category")) %></span></td>
                        <td class="num"><%= Fmt.integer(c.get("impressions")) %></td>
                        <td class="num"><%= Fmt.integer(c.get("clicks")) %></td>
                        <td class="num"><%= Fmt.ctr(c.get("clicks"), c.get("impressions")) %></td>
                        <td class="num">¥<%= Fmt.money(c.get("gross")) %></td>
                        <td class="num strong">¥<%= Fmt.money(c.get("income")) %></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
