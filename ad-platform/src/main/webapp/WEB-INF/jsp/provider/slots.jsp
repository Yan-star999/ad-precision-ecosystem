<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    List<Map<String, Object>> slots = (List<Map<String, Object>>) request.getAttribute("slots");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "广告位管理");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/provider-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Ad Slots</div>
                <h1 class="page-title">广告位管理</h1>
                <p class="page-sub">广告位属于本媒体会员。媒体网站在调用广告接口时传入 slotCode，平台只返回该广告位所属媒体名下的匹配广告。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-primary" href="<%= ctx %>/provider/slot">＋ 新增广告位</a>
            </div>
        </div>

        <div class="alert-box blue" style="margin-bottom:18px">
            修改广告位编码（slotCode）、停用广告位会直接影响媒体站点的广告请求。演示站点的页面使用的默认编码：
            <span class="code">news_top_banner</span> <span class="code">news_sidebar</span> <span class="code">feed_inline</span> <span class="code">video_preroll</span>。
        </div>

        <section class="card">
            <div class="table-wrap">
                <table class="data">
                    <thead><tr><th>广告位</th><th>类型</th><th>尺寸</th><th>底价</th><th>请求</th><th>曝光</th><th>点击</th><th>媒体收入</th><th>状态</th><th></th></tr></thead>
                    <tbody>
                    <% if (slots == null || slots.isEmpty()) { %>
                    <tr><td colspan="10"><div class="empty"><b>还没有广告位</b>点击“新增广告位”开始配置媒体流量。</div></td></tr>
                    <% } else { for (Map<String, Object> s : slots) { %>
                    <tr>
                        <td>
                            <div class="cell-main"><%= Html.esc(s.get("name")) %></div>
                            <span class="cell-sub mono"><%= Html.esc(s.get("slot_code")) %></span>
                        </td>
                        <td><span class="tag tag-purple"><%= Html.esc(s.get("format")) %></span></td>
                        <td class="num"><%= s.get("width") %> × <%= s.get("height") %></td>
                        <td class="num">¥<%= Fmt.money(s.get("floor_price")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("requests")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("impressions")) %></td>
                        <td class="num"><%= Fmt.integer(s.get("clicks")) %></td>
                        <td class="num strong">¥<%= Fmt.money(s.get("income")) %></td>
                        <td><span class="badge <%= "ENABLED".equals(s.get("status")) ? "b-active" : "b-disabled" %>"><%= "ENABLED".equals(s.get("status")) ? "启用" : "停用" %></span></td>
                        <td><a class="btn btn-sm btn-ghost" href="<%= ctx %>/provider/slot?id=<%= s.get("id") %>">编辑</a></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
