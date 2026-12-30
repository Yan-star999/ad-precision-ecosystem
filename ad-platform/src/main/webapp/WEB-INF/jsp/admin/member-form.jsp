<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Fmt, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> member = (Map<String, Object>) request.getAttribute("member");
    String formError = (String) request.getAttribute("formError");
    boolean isNew = member == null || member.get("api_key") == null;
    if (member == null) member = new LinkedHashMap<>();
    String type = String.valueOf(member.get("type") == null ? "ECOMMERCE" : member.get("type"));
    String status = String.valueOf(member.get("status") == null ? "ACTIVE" : member.get("status"));
    Object revenue = member.get("revenue_share");
    if (revenue == null || String.valueOf(revenue).isEmpty()) revenue = "0.8";
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", isNew ? "新增会员" : "会员详情");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/admin-nav.jspf"/>
    <main class="main">
        <jsp:include page="/WEB-INF/jsp/fragments/flash.jspf"/>
        <div class="page-head">
            <div>
                <div class="eyebrow"><a href="<%= ctx %>/admin/members">会员管理</a> / <%= isNew ? "新增" : "详情" %></div>
                <h1 class="page-title"><%= isNew ? "接入新会员" : Html.esc(member.get("name")) %></h1>
                <p class="page-sub"><%= isNew ? "录入电商网站或媒体网站信息，平台会自动为其生成 API 密钥。" : "维护会员信息、媒体分成比例与接口凭据，并管理会员状态。" %></p>
            </div>
            <div class="head-actions">
                <a class="btn btn-ghost" href="<%= ctx %>/admin/members">返回列表</a>
            </div>
        </div>

        <% if (formError != null) { %><div class="form-error"><%= Html.esc(formError) %></div><% } %>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <h2 class="card-title">基本信息</h2>
                    <% if (!isNew) { %><span class="badge <%= "ACTIVE".equals(status) ? "b-active" : "b-disabled" %>"><%= "ACTIVE".equals(status) ? "启用" : "停用" %></span><% } %>
                </div>
                <div class="card-body">
                    <form method="post" action="<%= ctx %>/admin/member">
                        <input type="hidden" name="id" value="<%= member.get("id") == null ? 0 : member.get("id") %>">
                        <div class="form-grid">
                            <div class="field">
                                <label>会员类型 <span class="req">*</span></label>
                                <% if (isNew) { %>
                                <select class="select" name="type">
                                    <option value="ECOMMERCE" <%= "ECOMMERCE".equals(type) ? "selected" : "" %>>电商网站（ECOMMERCE）</option>
                                    <option value="MEDIA" <%= "MEDIA".equals(type) ? "selected" : "" %>>媒体网站（MEDIA）</option>
                                </select>
                                <% } else { %>
                                <input class="input" value="<%= "ECOMMERCE".equals(type) ? "电商网站（ECOMMERCE）" : "媒体网站（MEDIA）" %>" disabled>
                                <input type="hidden" name="type" value="<%= Html.attr(type) %>">
                                <% } %>
                            </div>
                            <div class="field">
                                <label>会员编码 <span class="req">*</span></label>
                                <% if (isNew) { %>
                                <input class="input mono" name="memberCode" value="<%= Html.attr(member.get("member_code")) %>"
                                       placeholder="例如 EC_STARMALL" pattern="[A-Za-z][A-Za-z0-9_]{2,39}" required>
                                <span class="hint">大写字母开头，仅含大写字母、数字、下划线；提交后不可修改。</span>
                                <% } else { %>
                                <input class="input mono" value="<%= Html.attr(member.get("member_code")) %>" disabled>
                                <% } %>
                            </div>
                            <div class="field full">
                                <label>会员名称 <span class="req">*</span></label>
                                <input class="input" name="name" value="<%= Html.attr(member.get("name")) %>" maxlength="100" required>
                            </div>
                            <div class="field full">
                                <label>站点地址</label>
                                <input class="input" name="domain" value="<%= Html.attr(member.get("domain")) %>" placeholder="例如 http://localhost:8080/ecommerce">
                                <span class="hint">用于平台记录会员站点展示地址，不会由平台后台直接访问。</span>
                            </div>
                            <div class="field">
                                <label>联系人</label>
                                <input class="input" name="contactName" value="<%= Html.attr(member.get("contact_name")) %>" maxlength="80">
                            </div>
                            <div class="field">
                                <label>联系邮箱</label>
                                <input class="input" type="email" name="contactEmail" value="<%= Html.attr(member.get("contact_email")) %>" maxlength="120">
                            </div>
                            <div class="field">
                                <label>媒体分成比例</label>
                                <input class="input" name="revenueShare" type="number" step="0.0001" min="0" max="1" value="<%= Html.attr(revenue) %>">
                                <span class="hint">0~1 之间，仅媒体会员生效。0.8 表示媒体获得 80%，平台服务费 20%；电商会员固定为 1。</span>
                            </div>
                            <div class="field">
                                <label>状态</label>
                                <select class="select" name="status">
                                    <option value="ACTIVE" <%= "ACTIVE".equals(status) ? "selected" : "" %>>启用</option>
                                    <option value="DISABLED" <%= "DISABLED".equals(status) ? "selected" : "" %>>停用</option>
                                </select>
                                <span class="hint">停用后该会员的网站无法调用平台开放 API。</span>
                            </div>
                        </div>
                        <div class="form-actions">
                            <button class="btn btn-primary" type="submit"><%= isNew ? "创建会员并生成密钥" : "保存修改" %></button>
                            <a class="btn btn-ghost" href="<%= ctx %>/admin/members">取消</a>
                        </div>
                    </form>
                </div>
            </section>

            <div class="stack">
                <% if (!isNew) { %>
                <section class="card">
                    <div class="card-head">
                        <div>
                            <h2 class="card-title">API 接入凭据</h2>
                            <p class="card-sub">请复制到对应站点的 application.properties</p>
                        </div>
                        <span class="tag tag-amber">敏感信息</span>
                    </div>
                    <div class="card-body">
                        <div class="code-list">
                            <div class="code-row"><b>X-Member-Code</b><span class="code"><%= Html.esc(member.get("member_code")) %></span></div>
                            <div class="code-row"><b>X-Api-Key</b><span class="code"><%= Html.esc(member.get("api_key")) %></span></div>
                            <div class="code-row"><b>API Secret</b><span class="code"><%= Html.esc(member.get("api_secret")) %></span></div>
                        </div>
                        <div class="alert-box" style="margin-top:14px">
                            API Secret 仅用于 HMAC-SHA256 请求签名，请妥善保管，不要展示在前端页面或提交到公开仓库。
                        </div>
                    </div>
                </section>
                <% } %>

                <section class="card">
                    <div class="card-head"><h2 class="card-title">接入说明</h2></div>
                    <div class="card-body">
                        <div class="list">
                            <div class="list-item">
                                <span class="icon-box">1</span>
                                <div class="list-body"><span class="list-title">配置站点参数</span><span class="list-sub">将会员编码、API Key 与 Secret 写入对应站点配置，并确保 platform.base-url 指向本平台。</span></div>
                            </div>
                            <div class="list-item">
                                <span class="icon-box">2</span>
                                <div class="list-body"><span class="list-title">电商会员上报行为</span><span class="list-sub">调用 POST /api/v1/behavior 实时上报浏览行为；调用 /api/v1/campaigns/submit 提交广告。</span></div>
                            </div>
                            <div class="list-item">
                                <span class="icon-box">3</span>
                                <div class="list-body"><span class="list-title">媒体会员请求与回传</span><span class="list-sub">调用 /api/v1/ad/serve 获取精准广告；调用 /api/v1/ad/impression 与 /api/v1/ad/click 回传曝光点击。</span></div>
                            </div>
                        </div>
                    </div>
                    <div class="card-foot">
                        <span>接口签名算法见项目 README「开放 API」章节</span>
                    </div>
                </section>
            </div>
        </div>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
