.pragma library

function formatTokens(n) {
    n = Number(n) || 0;
    if (n >= 1e9) return trimZero((n / 1e9).toFixed(1)) + "B";
    if (n >= 1e6) return trimZero((n / 1e6).toFixed(1)) + "M";
    if (n >= 1e3) return trimZero((n / 1e3).toFixed(1)) + "k";
    return String(Math.round(n));
}

function formatFull(n) {
    n = Math.round(Number(n) || 0);
    return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ",");
}

function formatCost(c) {
    c = Number(c) || 0;
    if (c <= 0) return "$0.00";
    if (c < 0.01) return "<$0.01";
    return "$" + c.toFixed(2);
}

function trimZero(s) {
    return String(s).replace(/\.0$/, "");
}

function shellQuote(s) {
    return "'" + String(s).replace(/'/g, "'\\''") + "'";
}