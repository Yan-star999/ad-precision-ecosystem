<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.*, com.adcloud.platform.util.Html" %>
<%
    Map<String, Object> slot = (Map<String, Object>) request.getAttribute("slot");
    long slotId = slot == null || slot.get("id") == null ? 0L : ((Number) slot.get("id")).longValue();
    boolean isNew = slotId <= 0;
    if (slot == null) slot = new LinkedHashMap<>();
    List<String> formats = (List<String>) request.getAttribute("formats");
    String formError = (String) request.getAttribute("formError");
    String format = String.valueOf(slot.get("format") == null ? "BANNER" : slot.get("format"));
    String status = String.valueOf(slot.get("status") == null ? "ENABLED" : slot.get("status"));
    String ctx = request.getContextPath();
    request.setAttribute("pageTitle", isNew ? "新增广告位" : "编辑广告位");
%>
<jsp:include page="/WEB-INF/jsp/fragments/head.jspf"/>
<div class="shell">
    <jsp:include page="/WEB-INF/jsp/fragments/provider-nav.jspf"/>
    <main class="main">
        <div class="page-head">
            <div>
                <div class="eyebrow"><a href="<%= ctx %>/provider/slots">广告位管理</a> / <%= isNew ? "新增" : "编辑" %></div>
                <h1 class="page-title"><%= isNew ? "新增广告位" : Html.esc(slot.get("name")) %></h1>
                <p class="page-sub"><%= isNew ? "创建后，把广告位编码（slotCode）配置到媒体站点的广告位中即可开始使用。" : "编辑广告位名称、尺寸、底价、展示类型或启停状态。编码创建后不可修改。" %></p>
            </div>
            <div class="head-actions"><a class="btn btn-ghost" href="<%= ctx %>/provider/slots">返回列表</a></div>
        </div>

        <% if (formError != null) { %><div class="form-error"><%= Html.esc(formError) %></div><% } %>

        <div class="two-col">
            <section class="card">
                <div class="card-head">
                    <h2 class="card-title">广告位信息</h2>
                    <% if (!isNew) { %><span class="badge <%= "ENABLED".equals(status) ? "b-active" : "b-disabled" %>"><%= "ENABLED".equals(status) ? "启用" : "停用" %></span><% } %>
                </div>
                <div class="card-body">
                    <form method="post" action="<%= ctx %>/provider/slot">
                        <input type="hidden" name="id" value="<%= slot.get("id") == null ? 0 : slot.get("id") %>">
                        <div class="form-grid">
                            <div class="field">
                                <label>广告位编码 slotCode <span class="req">*</span></label>
                                <input class="input mono" name="slotCode" value="<%= Html.attr(slot.get("slot_code")) %>"
                                       placeholder="例如 news_home_hero" pattern="[a-z][a-z0-9_]{2,39}"
                                       <%= isNew ? "required" : "disabled" %>>
                                <% if (isNew) { %><span class="hint">小写字母开头，仅含小写字母、数字、下划线；创建后不可修改。</span>
                                <% } else { %><input type="hidden" name="slotCode" value="<%= Html.attr(slot.get("slot_code")) %>"><span class="hint">已有广告位编码不可修改。</span><% } %>
                            </div>
                            <div class="field">
                                <label>展示名称 <span class="req">*</span></label>
                                <input class="input" name="name" maxlength="100" value="<%= Html.attr(slot.get("name")) %>" placeholder="例如 首页顶部通栏" required>
                            </div>
                            <div class="field">
                                <label>广告位类型 <span class="req">*</span></label>
                                <select class="select" name="format">
                                    <% for (String f : formats) { %>
                                    <option value="<%= f %>" <%= f.equals(format) ? "selected" : "" %>><%= "BANNER".equals(f) ? "BANNER · 横幅图形" : ("FEED".equals(f) ? "FEED · 信息流卡片" : "VIDEO · 视频前贴片") %></option>
                                    <% } %>
                                </select>
                            </div>
                            <div class="field">
                                <label>底价（元）</label>
                                <input class="input" name="floorPrice" type="number" step="0.01" min="0" value="<%= Html.attr(slot.get("floor_price") == null ? "0.00" : slot.get("floor_price")) %>">
                                <span class="hint">用于广告位报价参考，当前演示版不在自动计费中使用。</span>
                            </div>
                            <div class="field">
                                <label>宽度（px） <span class="req">*</span></label>
                                <input class="input" name="width" type="number" min="1" max="5000" value="<%= Html.attr(slot.get("width") == null ? "1200" : slot.get("width")) %>" required>
                            </div>
                            <div class="field">
                                <label>高度（px） <span class="req">*</span></label>
                                <input class="input" name="height" type="number" min="1" max="5000" value="<%= Html.attr(slot.get("height") == null ? "160" : slot.get("height")) %>" required>
                            </div>
                            <div class="field full">
                                <label>广告位说明</label>
                                <textarea class="textarea" name="description" maxlength="255" placeholder="例如：首页首屏顶部通栏，适合品牌曝光。"><%= Html.esc(slot.get("description")) %></textarea>
                            </div>
                            <div class="field">
                                <label>状态</label>
                                <select class="select" name="status">
                                    <option value="ENABLED" <%= "ENABLED".equals(status) ? "selected" : "" %>>启用（正常返回广告）</option>
                                    <option value="DISABLED" <%= "DISABLED".equals(status) ? "selected" : "" %>>停用（不返回广告）</option>
                                </select>
                            </div>
                        </div>
                        <div class="form-actions">
                            <button class="btn btn-primary" type="submit"><%= isNew ? "创建广告位" : "保存修改" %></button>
                            <a class="btn btn-ghost" href="<%= ctx %>/provider/slots">取消</a>
                        </div>
                    </form>
                </div>
            </section>

            <section class="card">
                <div class="card-head"><h2 class="card-title">工作方式</h2></div>
                <div class="card-body">
                    <div class="list">
                        <div class="list-item"><span class="icon-box">1</span><div class="list-body"><span class="list-title">媒体站点带 uid 请求广告</span><span class="list-sub">使用 slotCode 指定广告位，平台校验广告位是否归属当前媒体会员。</span></div></div>
                        <div class="list-item"><span class="icon-box">2</span><div class="list-body"><span class="list-title">平台只返回匹配广告</span><span class="list-sub">访客兴趣分类与广告分类一致、审核通过、预算未耗尽且处于投放中。</span></div></div>
                        <div class="list-item"><span class="icon-box">3</span><div class="list-body"><span class="list-title">曝光与点击回传</span><span class="list-sub">媒体回传事件后形成计费流水，CPM 按曝光、CPC 按点击计费。</span></div></div>
                        <div class="list-item"><span class="icon-box">4</span><div class="list-body"><span class="list-title">平台生成结算单</span><span class="list-sub">按会员分成比例给媒体结算，结算单在「结算账单」中可查。</span></div></div>
                    </div>
                </div>
            </section>
        </div>
    </main>
</div>
<jsp:include page="/WEB-INF/jsp/fragments/foot.jspf"/>
