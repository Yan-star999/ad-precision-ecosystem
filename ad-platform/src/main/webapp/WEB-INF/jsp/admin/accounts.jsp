<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    List<Map<String, Object>> accounts = (List<Map<String, Object>>) request.getAttribute("accounts");
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", "平台账号");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow">Accounts</div>
                <h1 class="page-title">平台账号</h1>
                <p class="page-sub">广告投放商账号属于电商商家，广告位提供者账号属于媒体会员。账号与会员的归属关系决定其可以管理的数据范围。</p>
            </div>
            <div class="head-actions">
                <a class="btn btn-primary" href="<%= ctx %>/admin/account">＋ 新建平台账号</a>
            </div>
        </div>

        <section class="card">
            <div class="table-wrap">
                <table class="data">
                    <thead>
                    <tr>
                        <th>账号</th>
                        <th>角色</th>
                        <th>归属会员</th>
                        <th>商家归属</th>
                        <th>最近登录</th>
                        <th>状态</th>
                        <th></th>
                    </tr>
                    </thead>
                    <tbody>
                    <% if (accounts == null || accounts.isEmpty()) { %>
                    <tr><td colspan="7"><div class="empty"><b>暂无平台账号</b></div></td></tr>
                    <% } else { for (Map<String, Object> a : accounts) {
                        String role = String.valueOf(a.get("role"));
                        String roleLabel = "ADMIN".equals(role) ? "系统管理员" : ("ADVERTISER".equals(role) ? "广告投放商" : "广告位提供者");
                        String initial = String.valueOf(a.get("display_name")).substring(0, 1);
                    %>
                    <tr>
                        <td>
                            <div class="table-prod">
                                <span class="avatar"><%= Html.esc(initial) %></span>
                                <div>
                                    <div class="cell-main"><%= Html.esc(a.get("display_name")) %></div>
                                    <span class="cell-sub mono">@<%= Html.esc(a.get("username")) %> · #<%= a.get("id") %></span>
                                </div>
                            </div>
                        </td>
                        <td><span class="role-tag role-<%= role %>"><%= roleLabel %></span></td>
                        <td>
                            <% if (a.get("member_name") != null) { %>
                            <div class="cell-main"><%= Html.esc(a.get("member_name")) %></div>
                            <span class="cell-sub mono"><%= Html.esc(a.get("member_code")) %></span>
                            <% } else { %>
                            <span class="muted">平台内部</span>
                            <% } %>
                        </td>
                        <td>
                            <% if (a.get("merchant_name") != null) { %>
                            <div><%= Html.esc(a.get("merchant_name")) %></div>
                            <span class="cell-sub">商家 ID #<%= a.get("merchant_id") %></span>
                            <% } else { %>
                            <span class="muted">—</span>
                            <% } %>
                        </td>
                        <td class="num"><%= a.get("last_login_at") == null ? "从未登录" : Fmt.shortDate(a.get("last_login_at")) %></td>
                        <td><span class="badge <%= "ACTIVE".equals(a.get("status")) ? "b-active" : "b-disabled" %>"><%= "ACTIVE".equals(a.get("status")) ? "正常" : "停用" %></span></td>
                        <td><a class="btn btn-sm btn-ghost" href="<%= ctx %>/admin/account?id=<%= a.get("id") %>">编辑</a></td>
                    </tr>
                    <% } } %>
                    </tbody>
                </table>
            </div>
        </section>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
