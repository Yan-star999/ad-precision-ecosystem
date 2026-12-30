<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> account = (Map<String, Object>) request.getAttribute("account");
    String formError = (String) request.getAttribute("formError");
    Boolean isNewAttr = (Boolean) request.getAttribute("isNew");
    boolean isNew = isNewAttr == null ? account == null : isNewAttr;
    if (account == null) account = new LinkedHashMap<>();
    String ctx = request.getContextPath();
    List<Map<String, Object>> members = (List<Map<String, Object>>) request.getAttribute("members");
    String role = String.valueOf(account.get("role") == null ? request.getAttribute("presetRole") : account.get("role"));
    if ("null".equals(role) || role.isEmpty()) role = "ADVERTISER";
    String status = String.valueOf(account.get("status") == null ? "ACTIVE" : account.get("status"));
    boolean showMember = !"ADMIN".equals(role);
    boolean showMerchant = "ADVERTISER".equals(role);
    request.setAttribute("pageTitle", isNew ? "新建平台账号" : "编辑平台账号");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <div class="page-head">
            <div>
                <div class="eyebrow"><a href="<%= ctx %>/admin/accounts">平台账号</a> / <%= isNew ? "新建" : "编辑" %></div>
                <h1 class="page-title"><%= isNew ? "新建平台账号" : Html.esc(account.get("display_name")) %></h1>
                <p class="page-sub"><%= isNew ? "为电商商家创建广告投放商账号，或为媒体会员创建广告位提供者账号。" : "可以修改显示名称、邮箱、状态与密码；角色、登录名与归属会员创建后不可更改。" %></p>
            </div>
            <div class="head-actions"><a class="btn btn-ghost" href="<%= ctx %>/admin/accounts">返回列表</a></div>
        </div>

        <% if (formError != null) { %><div class="form-error"><%= Html.esc(formError) %></div><% } %>

        <section class="card">
            <div class="card-head">
                <h2 class="card-title">账号信息</h2>
                <span class="role-tag role-<%= role %>"><%= "ADMIN".equals(role) ? "系统管理员" : ("ADVERTISER".equals(role) ? "广告投放商" : "广告位提供者") %></span>
            </div>
            <div class="card-body">
                <form method="post" action="<%= ctx %>/admin/account">
                    <input type="hidden" name="id" value="<%= account.get("id") == null ? 0 : account.get("id") %>">
                    <div class="form-grid">
                        <div class="field">
                            <label>账号角色 <span class="req">*</span></label>
                            <% if (isNew) { %>
                            <select class="select" name="role" id="roleSelect">
                                <option value="ADVERTISER" <%= "ADVERTISER".equals(role) ? "selected" : "" %>>广告投放商（属于电商商家）</option>
                                <option value="SLOT_PROVIDER" <%= "SLOT_PROVIDER".equals(role) ? "selected" : "" %>>广告位提供者（属于媒体会员）</option>
                                <option value="ADMIN" <%= "ADMIN".equals(role) ? "selected" : "" %>>系统管理员</option>
                            </select>
                            <% } else { %>
                            <input class="input" value="<%= "ADMIN".equals(role) ? "系统管理员" : ("ADVERTISER".equals(role) ? "广告投放商" : "广告位提供者") %>" disabled>
                            <input type="hidden" name="role" value="<%= Html.attr(role) %>">
                            <% } %>
                        </div>
                        <div class="field">
                            <label>登录名 <span class="req">*</span></label>
                            <input class="input mono" name="username" value="<%= Html.attr(account.get("username")) %>"
                                   pattern="[A-Za-z0-9_.\-]{3,50}" <%= isNew ? "required" : "disabled" %>
                                   placeholder="3-50 位字母、数字、下划线、点或短横线">
                            <% if (!isNew) { %><span class="hint">登录名创建后不可修改。</span><% } %>
                        </div>
                        <div class="field">
                            <label>显示名称 <span class="req">*</span></label>
                            <input class="input" name="displayName" value="<%= Html.attr(account.get("display_name")) %>" maxlength="80" required placeholder="例如 星野数码旗舰店">
                        </div>
                        <div class="field">
                            <label>联系邮箱</label>
                            <input class="input" type="email" name="email" value="<%= Html.attr(account.get("email")) %>" maxlength="120">
                        </div>
                        <div class="field">
                            <label><%= isNew ? "初始密码" : "重置密码（留空则不修改）" %> <span class="req"><%= isNew ? "*" : "" %></span></label>
                            <input class="input" type="password" name="password" minlength="6" <%= isNew ? "required" : "" %> placeholder="至少 6 位">
                            <span class="hint">密码使用 PBKDF2-HMAC-SHA256 加盐存储。</span>
                        </div>
                        <div class="field">
                            <label>状态</label>
                            <select class="select" name="status">
                                <option value="ACTIVE" <%= "ACTIVE".equals(status) ? "selected" : "" %>>正常</option>
                                <option value="DISABLED" <%= "DISABLED".equals(status) ? "selected" : "" %>>停用</option>
                            </select>
                        </div>

                        <div class="field" data-role="MEMBER" style="<%= showMember ? "" : "display:none" %>">
                            <label>归属会员 <span class="req">*</span></label>
                            <select class="select" name="memberId" <%= !isNew ? "disabled" : "" %>>
                                <option value="">请选择会员</option>
                                <% for (Map<String, Object> m : members) {
                                    boolean selected = account.get("member_id") != null && String.valueOf(account.get("member_id")).equals(String.valueOf(m.get("id")));
                                %>
                                <option value="<%= m.get("id") %>" <%= selected ? "selected" : "" %>><%= "ECOMMERCE".equals(m.get("type")) ? "电商" : "媒体" %> · <%= Html.esc(m.get("name")) %>（<%= Html.esc(m.get("member_code")) %>）</option>
                                <% } %>
                            </select>
                            <span class="hint">广告投放商须选择电商会员；广告位提供者须选择媒体会员。</span>
                            <% if (!isNew) { %><span class="hint">归属会员创建后不可更改。</span><% } %>
                        </div>
                        <div class="field" data-role="ADVERTISER" style="<%= showMerchant ? "" : "display:none" %>">
                            <label>商家 ID <span class="req">*</span></label>
                            <input class="input" name="merchantId" type="number" min="1" value="<%= Html.attr(account.get("merchant_id")) %>" placeholder="与电商站商家 ID 对应">
                            <span class="hint">用于把电商站提交的广告归属到本商家。</span>
                        </div>
                        <div class="field" data-role="ADVERTISER" style="<%= showMerchant ? "" : "display:none" %>">
                            <label>商家名称 <span class="req">*</span></label>
                            <input class="input" name="merchantName" value="<%= Html.attr(account.get("merchant_name")) %>" maxlength="100" placeholder="例如 星野数码旗舰店">
                        </div>
                    </div>

                    <div class="form-actions">
                        <button class="btn btn-primary" type="submit"><%= isNew ? "创建账号" : "保存修改" %></button>
                        <a class="btn btn-ghost" href="<%= ctx %>/admin/accounts">取消</a>
                    </div>
                </form>
            </div>
        </section>
    </main>
</div>
<script>
    (function () {
        var roleSelect = document.getElementById('roleSelect');
        if (!roleSelect) return;
        function refresh() {
            var role = roleSelect.value;
            document.querySelectorAll('[data-role]').forEach(function (el) {
                var target = el.getAttribute('data-role');
                var show = target === role || (target === 'MEMBER' && role !== 'ADMIN');
                el.style.display = show ? '' : 'none';
            });
        }
        roleSelect.addEventListener('change', refresh);
        refresh();
    })();
</script>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
