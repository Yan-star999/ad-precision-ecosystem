<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, java.math.BigDecimal, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    List<Map<String, Object>> memberBalances = (List<Map<String, Object>>) request.getAttribute("memberBalances");
    List<Map<String, Object>> settlements = (List<Map<String, Object>>) request.getAttribute("settlements");
    List<Map<String, Object>> recentBilling = (List<Map<String, Object>>) request.getAttribute("recentBilling");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "结算中心");
    BigDecimal unsettledGross = BigDecimal.ZERO;
    BigDecimal unsettledIncome = BigDecimal.ZERO;
    if (memberBalances != null) {
        for (Map<String, Object> b : memberBalances) {
            if (b.get("gross") != null) unsettledGross = unsettledGross.add((BigDecimal) b.get("gross"));
            if (b.get("media_income") != null) unsettledIncome = unsettledIncome.add((BigDecimal) b.get("media_income"));
        }
    }
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Settlement</div>
                <h1 class="page-title">结算中心</h1>
                <p class="page-sub">媒体每回传一次曝光或点击，平台都会按广告计费模式生成计费记录。管理员按媒体生成结算单，锁定该媒体当前所有未结算记录。</p>
            </div>
            <div class="head-actions">
                <span class="tag tag-amber">待结算流水 ¥<%= Fmt.money(unsettledGross) %></span>
            </div>
        </div>

        <div class="stats">
            <div class="stat">
                <div class="stat-label"><i>¥</i> 待结算广告流水</div>
                <div class="stat-value">¥<%= Fmt.money(unsettledGross) %></div>
                <div class="stat-note">广告主消耗中尚未生成结算单的部分</div>
            </div>
            <div class="stat teal">
                <div class="stat-label"><i>媒</i> 待结算媒体应得</div>
                <div class="stat-value">¥<%= Fmt.money(unsettledIncome) %></div>
                <div class="stat-note">按各媒体会员分成比例计算</div>
            </div>
            <div class="stat purple">
                <div class="stat-label"><i>单</i> 历史结算单</div>
                <div class="stat-value"><%= settlements == null ? 0 : settlements.size() %></div>
                <div class="stat-note">每次结算都会保留完整统计</div>
            </div>
            <div class="stat amber">
                <div class="stat-label"><i>规</i> 计费规则</div>
                <div class="stat-value" style="font-size:18px">CPM / CPC</div>
                <div class="stat-note">CPM 按千次曝光计费，CPC 按点击计费</div>
            </div>
        </div>

        <section class="card">
            <div class="card-head">
                <div>
                    <h2 class="card-title">媒体会员待结算余额</h2>
                    <p class="card-sub">结算后对应记录会出现在下方结算单中，媒体合作方后台也可查看</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead>
                    <tr>
                        <th>媒体会员</th>
                        <th>事件数</th>
                        <th>曝光</th>
                        <th>点击</th>
                        <th>广告流水</th>
                        <th>媒体应得</th>
                        <th>平台服务费</th>
                        <th>结算区间</th>
                        <th></th>
                    </tr>
                    </thead>
                    <tbody>
                    <% if (memberBalances == null || memberBalances.isEmpty()) { %>
                    <tr><td colspan="9"><div class="empty"><b>还没有媒体会员</b></div></td></tr>
                    <% } else { for (Map<String, Object> b : memberBalances) {
                        long events = Fmt.number(b.get("event_count"));
                    %>
                    <tr>
                        <td>
                            <div class="cell-main"><%= Html.esc(b.get("name")) %></div>
                            <span class="cell-sub mono"><%= Html.esc(b.get("member_code")) %></span>
                        </td>
                        <td class="num"><%= Fmt.integer(b.get("event_count")) %></td>
                        <td class="num"><%= Fmt.integer(b.get("impressions")) %></td>
                        <td class="num"><%= Fmt.integer(b.get("clicks")) %></td>
                        <td class="num strong">¥<%= Fmt.money(b.get("gross")) %></td>
                        <td class="num strong" style="color:var(--teal)">¥<%= Fmt.money(b.get("media_income")) %></td>
                        <td class="num">¥<%= Fmt.money(b.get("platform_fee")) %></td>
                        <td class="tiny muted">
                            <%= b.get("first_event") == null ? "—" : Fmt.shortDate(b.get("first_event")) %>
                            <br>~ <%= b.get("last_event") == null ? "—" : Fmt.shortDate(b.get("last_event")) %>
                        </td>
                        <td>
                            <% if (events > 0) { %>
                            <form class="inline-form" method="post" action="<%= ctx %>/admin/settlements"
                                  onsubmit="return confirm('确认为【<%= Html.attr(b.get("name")) %>】生成结算单？本次将结算全部 <%= events %> 条未结算事件，操作不可撤销。');">
                                <input type="hidden" name="memberId" value="<%= b.get("id") %>">
                                <button class="btn btn-sm btn-primary" type="submit">生成结算单</button>
                            </form>
                            <% } else { %>
                            <span class="muted tiny">暂无待结算</span>
                            <% } %>
                        </td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>

        <section class="card section-gap">
            <div class="card-head">
                <div>
                    <h2 class="card-title">历史结算单</h2>
                    <p class="card-sub">结算单生成时即记录该批次的曝光、点击、流水与分成</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead>
                    <tr>
                        <th>结算单号</th>
                        <th>媒体会员</th>
                        <th>结算区间</th>
                        <th>曝光</th>
                        <th>点击</th>
                        <th>广告流水</th>
                        <th>媒体应得</th>
                        <th>平台服务费</th>
                        <th>状态</th>
                    </tr>
                    </thead>
                    <tbody>
                    <% if (settlements == null || settlements.isEmpty()) { %>
                    <tr><td colspan="9"><div class="empty"><b>还没有结算单</b>在上方选择有未结算流水的媒体生成第一张结算单。</div></td></tr>
                    <% } else { for (Map<String, Object> s : settlements) { %>
                    <tr>
                        <td class="mono tiny"><%= Html.esc(s.get("settlement_no")) %></td>
                        <td><div class="cell-main"><%= Html.esc(s.get("member_name")) %></div></td>
                        <td class="tiny muted"><%= Fmt.date(s.get("period_start")) %> ~ <%= Fmt.date(s.get("period_end")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("impression_count")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("click_count")) %></td>
                        <td class="num">¥<%= Fmt.money(s.get("gross_amount")) %></td>
                        <td class="num strong">¥<%= Fmt.money(s.get("media_income")) %></td>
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
                    <p class="card-sub">每次曝光和点击都会记录，免费行为金额为 0，仍计入结算单的事件数</p>
                </div>
            </div>
            <div class="table-wrap">
                <table class="data">
                    <thead>
                    <tr>
                        <th>时间</th>
                        <th>媒体</th>
                        <th>广告位</th>
                        <th>广告</th>
                        <th>事件</th>
                        <th>广告主消耗</th>
                        <th>媒体收入</th>
                        <th>状态</th>
                    </tr>
                    </thead>
                    <tbody>
                    <% if (recentBilling == null || recentBilling.isEmpty()) { %>
                    <tr><td colspan="8"><div class="empty"><b>暂无计费流水</b>媒体回传曝光或点击后会出现在这里。</div></td></tr>
                    <% } else { for (Map<String, Object> b : recentBilling) { %>
                    <tr>
                        <td class="num tiny"><%= Fmt.shortDate(b.get("event_time")) %></td>
                        <td><%= Html.esc(b.get("media_name")) %></td>
                        <td class="mono tiny"><%= Html.esc(b.get("slot_code")) %></td>
                        <td><%= Html.esc(b.get("campaign_name")) %></td>
                        <td><span class="tag <%= "CLICK".equals(b.get("event_type")) ? "tag-purple" : "tag-blue" %>"><%= "CLICK".equals(b.get("event_type")) ? "点击" : "曝光" %></span></td>
                        <td class="num">¥<%= Fmt.money(b.get("cost")) %></td>
                        <td class="num">¥<%= Fmt.money(b.get("media_income")) %></td>
                        <td><%= b.get("settlement_id") == null ? "<span class=\"tag tag-amber\">未结算</span>" : "<span class=\"tag tag-teal\">已结算 #" + b.get("settlement_id") + "</span>" %></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
