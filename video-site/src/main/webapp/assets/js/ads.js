/* 曝光上报：广告进入视口后调用媒体站的 /api/ad/impression，由媒体服务端回传广告平台。 */
(function () {
    var seen = [];
    function report(el) {
        if (!el || seen.indexOf(el) >= 0) return;
        seen.push(el);
        var requestId = el.getAttribute('data-request-id');
        var campaignId = el.getAttribute('data-campaign-id');
        var url = el.getAttribute('data-imp-url');
        if (!requestId || !campaignId || !url) return;
        var data = new URLSearchParams();
        data.set('requestId', requestId);
        data.set('campaignId', campaignId);
        try {
            if (navigator.sendBeacon) {
                navigator.sendBeacon(url, data);
            } else {
                fetch(url, { method: 'POST', body: data, keepalive: true, credentials: 'same-origin' });
            }
        } catch (e) {
            // 曝光上报失败不影响用户浏览
        }
    }

    var nodes = document.querySelectorAll('[data-ad-impression]');
    if (!nodes.length) return;

    if ('IntersectionObserver' in window) {
        var observer = new IntersectionObserver(function (entries) {
            entries.forEach(function (entry) {
                if (entry.isIntersecting) {
                    report(entry.target);
                    observer.unobserve(entry.target);
                }
            });
        }, { threshold: 0.35 });
        nodes.forEach(function (node) { observer.observe(node); });
    } else {
        nodes.forEach(report);
    }

    nodes.forEach(function (node) {
        var link = node.querySelector('a');
        if (link) {
            link.addEventListener('click', function () { report(node); });
        }
    });
})();
