<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> summary = (Map<String, Object>) request.getAttribute("summary");
    List<Map<String, Object>> settlements = (List<Map<String, Object>>) request.getAttribute("settlements");
    List<Map<String, Object>> records = (List<Map<String, Object>>) request.getAttribute("records");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "结算账单");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/provider-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Settlement</div>
                <h1 class="page-title">结算账单</h1>
                <p class="page-sub">平台管理员按媒体对未结算的曝光、点击流水生成结算单。结算单金额按媒体会员分成比例计算，媒体侧只读查看。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-ghost" href="<%= ctx %>/provider/reports">数据报表</a>
            </div>
        </div>

        <div class="stats">
            <div class="stat">
                <div class="stat-label"><i>流</i> 累计广告流水</div>
                <div class="stat-value">¥<%= Fmt.money(summary.get("gross")) %></div>
                <div class="stat-note">广告主消耗总额</div>
            </div>
            <div class="stat teal">
                <div class="stat-label"><i>媒</i> 累计媒体收入</div>
                <div class="stat-value">¥<%= Fmt.money(summary.get("income")) %></div>
                <div class="stat-note">平台服务费 ¥<%= Fmt.money(summary.get("platform_fee")) %></div>
            </div>
            <div class="stat amber">
                <div class="stat-label"><i>待</i> 待结算收入</div>
                <div class="stat-value">¥<%= Fmt.money(summary.get("unsettled_income")) %></div>
                <div class="stat-note">等待平台管理员生成结算单</div>
            </div>
            <div class="stat purple">
                <div class="stat-label"><i>已</i> 已结算收入</div>
                <div class="stat-value">¥<%= Fmt.money(summary.get("settled_income")) %></div>
                <div class="stat-note">已生成结算单的媒体应得金额</div>
            </div>
        </div>

        <section class="card">
            <div class="card-head">
                <div>
                    <h2 class="card-title">历史结算单</h2>
                    <p class="card-sub">每张结算单记录结算区间、曝光、点击、广告流水与分成</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>结算单号</th><th>结算区间</th><th>曝光</th><th>点击</th><th>广告流水</th><th>媒体应得</th><th>平台服务费</th><th>状态</th></tr></thead>
                    <tbody>
                    <% if (settlements == null || settlements.isEmpty()) { %>
                    <tr><td colspan="8"><div class="empty"><b>还没有结算单</b>当平台管理员在结算中心为本媒体生成结算单后，这里会显示记录。</div></td></tr>
                    <% } else { for (Map<String, Object> s : settlements) { %>
                    <tr>
                        <td class="mono tiny"><%= Html.esc(s.get("settlement_no")) %></td>
                        <td class="tiny muted"><%= Fmt.date(s.get("period_start")) %> ~ <%= Fmt.date(s.get("period_end")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("impression_count")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("click_count")) %></td>
                        <td class="num">¥<%= Fmt.money(s.get("gross_amount")) %></td>
                        <td class="num strong" style="color:var(--teal)">¥<%= Fmt.money(s.get("media_income")) %></td>
                        <td class="num">¥<%= Fmt.money(s.get("platform_fee")) %></td>
                        <td><span class="badge b-active">已结算</span></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">最近计费流水</h2>
                    <p class="card-sub">最近 100 条事件，包含尚未结算的曝光与点击</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>时间</th><th>广告</th><th>广告位</th><th>事件</th><th>广告流水</th><th>媒体收入</th><th>结算单</th></tr></thead>
                    <tbody>
                    <% if (records == null || records.isEmpty()) { %>
                    <tr><td colspan="7"><div class="empty"><b>暂无计费流水</b>媒体回传曝光或点击后，计费流水会显示在这里。</div></td></tr>
                    <% } else { for (Map<String, Object> b : records) { %>
                    <tr>
                        <td class="num tiny"><%= Fmt.shortDate(b.get("event_time")) %></td>
                        <td><%= Html.esc(b.get("campaign_name")) %></td>
                        <td class="mono tiny"><%= Html.esc(b.get("slot_code")) %></td>
                        <td><span class="tag <%= "CLICK".equals(b.get("event_type")) ? "tag-purple" : "tag-blue" %>"><%= "CLICK".equals(b.get("event_type")) ? "点击" : "曝光" %></span></td>
                        <td class="num">¥<%= Fmt.money(b.get("cost")) %></td>
                        <td class="num">¥<%= Fmt.money(b.get("media_income")) %></td>
                        <td><%= b.get("settlement_no") == null ? "<span class=\"tag tag-amber\">未结算</span>" : "<span class=\"tag tag-teal mono\">" + Html.esc(b.get("settlement_no")) + "</span>" %></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
