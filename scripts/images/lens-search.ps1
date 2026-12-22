param(
    [Parameter(Mandatory = $true)][string]$Image,
    [Parameter(Mandatory = $true)][string]$Page
)
$ErrorActionPreference = "Stop"

try {
    $item = Get-Item -LiteralPath $Image
    if ($item.Length -eq 0) { throw "empty image" }
    $b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($item.FullName))
    Remove-Item -LiteralPath $item.FullName -Force -ErrorAction SilentlyContinue

    $html = @"
<!doctype html>
<html><head><meta charset="utf-8"><title>Google Lens</title>
<meta name="color-scheme" content="dark light">
<style>
  html, body { height: 100%; margin: 0; }
  body { display: grid; place-items: center; font: 15px system-ui, sans-serif; background: #fff; color: #5f6368; }
  @media (prefers-color-scheme: dark) { body { background: #1f1f1f; color: #9aa0a6; } }
  form { display: none; }
</style></head>
<body>
<p>Uploading to Google Lens&hellip;</p>
<form id="f" method="POST" enctype="multipart/form-data"><input type="file" name="encoded_image" id="i" hidden></form>
<script>
const bin = atob("$b64");
const bytes = new Uint8Array(bin.length);
for (let k = 0; k < bin.length; k++) bytes[k] = bin.charCodeAt(k);
const dt = new DataTransfer();
dt.items.add(new File([bytes], "image.png", { type: "image/png" }));
document.getElementById("i").files = dt.files;
const form = document.getElementById("f");
form.action = "https://lens.google.com/v3/upload?ep=ccm&s=&st=" + Date.now();
form.submit();
</script>
</body></html>
"@
    [IO.File]::WriteAllText($Page, $html, (New-Object Text.UTF8Encoding $false))
    Start-Process -FilePath $Page
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 1
}
