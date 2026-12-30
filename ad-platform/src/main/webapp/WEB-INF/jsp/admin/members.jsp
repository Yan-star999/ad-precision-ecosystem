<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    List<Map<String, Object>> members = (List<Map<String, Object>>) request.getAttribute("members");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "会员管理");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Members</div>
                <h1 class="page-title">会员管理</h1>
                <p class="page-sub">电商网站与媒体网站都是广告平台的会员。每个会员拥有独立的站点、数据库与接口密钥，平台不直接访问其业务数据库。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-primary" href="<%= ctx %>/admin/member">＋ 新增会员</a>
            </div>
        </div>

        <div class="alert-box blue" style="margin-bottom:18px">
            停用会员会立即阻止其调用平台开放 API：停用电商会员会让其广告不再被召回；停用媒体会员会让其广告请求与曝光回传失败。
            修改接口密钥后，请同步更新对应站点 <span class="code">application.properties</span> 中的 member 配置。
        </div>

        <section class="card">
            <div class="table-wrap">
                <table class="data">
                    <thead>
                    <tr>
                        <th>会员站点</th>
                        <th>类型</th>
                        <th>会员编码</th>
                        <th>API Key</th>
                        <th>关联资源</th>
                        <th>累计计费流水</th>
                        <th>媒体分成</th>
                        <th>状态</th>
                        <th></th>
                    </tr>
                    </thead>
                    <tbody>
                    <% if (members == null || members.isEmpty()) { %>
                    <tr><td colspan="9"><div class="empty"><b>还没有会员</b>点击右上角“新增会员”开始接入站点。</div></td></tr>
                    <% } else { for (Map<String, Object> m : members) {
                        String type = String.valueOf(m.get("type"));
                        String status = String.valueOf(m.get("status"));
                    %>
                    <tr>
                        <td>
                            <div class="cell-main"><%= Html.esc(m.get("name")) %></div>
                            <span class="cell-sub"><%= m.get("domain") == null || String.valueOf(m.get("domain")).isEmpty() ? "未填写站点地址" : Html.esc(m.get("domain")) %></span>
                        </td>
                        <td>
                            <span class="tag <%= "ECOMMERCE".equals(type) ? "tag-teal" : "tag-purple" %>"><%= "ECOMMERCE".equals(type) ? "电商" : "媒体" %></span>
                        </td>
                        <td class="mono tiny"><%= Html.esc(m.get("member_code")) %></td>
                        <td class="mono tiny"><%= Html.esc(m.get("api_key")) %></td>
                        <td>
                            <div class="tiny"><b><%= Fmt.integer(m.get("accounts")) %></b> 个账号 · <b><%= Fmt.integer(m.get("slots")) %></b> 个广告位</div>
                            <span class="cell-sub"><%= Fmt.integer(m.get("requests")) %> 次广告请求</span>
                        </td>
                        <td class="num strong">¥<%= Fmt.money(m.get("gross")) %></td>
                        <td class="num"><%= "MEDIA".equals(type) ? Fmt.pct(m.get("revenue_share"), 1) + "%" : "—" %></td>
                        <td><span class="badge <%= "ACTIVE".equals(status) ? "b-active" : "b-disabled" %>"><%= "ACTIVE".equals(status) ? "启用" : "停用" %></span></td>
                        <td class="nowrap"><a class="btn btn-sm btn-ghost" href="<%= ctx %>/admin/member?id=<%= m.get("id") %>">管理</a></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
