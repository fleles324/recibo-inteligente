#AutoIt3Wrapper_UseX64=n
#include <GUIConstantsEx.au3>
#include <WindowsConstants.au3>
#include <ComboConstants.au3>
#include <EditConstants.au3>
#include <GuiListView.au3>
#include <GDIPlus.au3>

Func _HtmlEncode($s)
    If IsString($s) = 0 Then Return $s
    $s = StringReplace($s, "&", "&amp;")
    $s = StringReplace($s, "<", "&lt;")
    $s = StringReplace($s, ">", "&gt;")
    $s = StringReplace($s, '"', "&quot;")
    $s = StringReplace($s, "'", "&#39;")
    Return $s
EndFunc

Func _CentenasPTBR($n)
    If $n = 0 Then Return ""
    Local $UN[10] = ["zero","um","dois","três","quatro","cinco","seis","sete","oito","nove"]
    Local $TEEN[10] = ["dez","onze","doze","treze","quatorze","quinze","dezesseis","dezessete","dezoito","dezenove"]
    Local $DEZ[10] = ["","","vinte","trinta","quarenta","cinquenta","sessenta","setenta","oitenta","noventa"]
    Local $CEN[10] = ["","cento","duzentos","trezentos","quatrocentos","quinhentos","seiscentos","setecentos","oitocentos","novecentos"]
    If $n = 100 Then Return "cem"
    Local $c = Int($n / 100)
    Local $r = Mod($n, 100)
    Local $res = ""
    If $c > 0 Then $res = $CEN[$c]
    If $r > 0 Then
        If $res <> "" Then $res &= " e "
        If $r < 10 Then
            $res &= $UN[$r]
        ElseIf $r < 20 Then
            $res &= $TEEN[$r - 10]
        Else
            Local $d = Int($r / 10)
            Local $u = Mod($r, 10)
            $res &= $DEZ[$d]
            If $u > 0 Then $res &= " e " & $UN[$u]
        EndIf
    EndIf
    Return $res
EndFunc

Func _NumeroPorExtensoPT($num)
    If $num = 0 Then Return "zero"
    Local $milhar = Int($num / 1000)
    Local $resto = Mod($num, 1000)
    Local $res = ""
    If $milhar > 0 Then
        If $milhar = 1 Then
            $res = "mil"
        Else
            $res = _CentenasPTBR($milhar) & " mil"
        EndIf
    EndIf
    If $resto > 0 Then
        If $res <> "" Then $res &= " e "
        $res &= _CentenasPTBR($resto)
    EndIf
    Return $res
EndFunc

Func _NumeroPorExtensoBRL($valor)
    Local $inteiro = Int($valor)
    Local $centavos = Round(($valor - $inteiro) * 100)
    If $centavos = 100 Then
        $inteiro += 1
        $centavos = 0
    EndIf
    Local $p1 = ""
    Local $p2 = ""
    If $inteiro > 0 Then
        $p1 = _NumeroPorExtensoPT($inteiro)
        If $inteiro = 1 Then
            $p1 &= " real"
        Else
            $p1 &= " reais"
        EndIf
    EndIf
    If $centavos > 0 Then
        $p2 = _NumeroPorExtensoPT($centavos)
        If $centavos = 1 Then
            $p2 &= " centavo"
        Else
            $p2 &= " centavos"
        EndIf
    EndIf
    If $p1 <> "" And $p2 <> "" Then Return $p1 & " e " & $p2
    If $p1 <> "" Then Return $p1
    If $p2 <> "" Then Return $p2
    Return "zero real"
EndFunc

Func _FillTemplate($tpl, $dict, $rawKeys)
    Local $keys = $dict.Keys()
    Local $res = $tpl
    For $i = 0 To UBound($keys) - 1
        Local $k = $keys[$i]
        Local $v = $dict.Item($k)
        Local $encode = True
        For $j = 0 To UBound($rawKeys) - 1
            If $k = $rawKeys[$j] Then
                $encode = False
                ExitLoop
            EndIf
        Next
        If $encode Then
            $v = _HtmlEncode($v)
        EndIf
        $res = StringReplace($res, "{{" & $k & "}}", $v, 0, 1)
    Next
    Return $res
EndFunc

Func _ImgTagFromPath($path, $height)
    If StringLeft(StringLower($path), 4) = "http" Or StringLeft(StringLower($path), 5) = "https" Then
        Return '<img src="' & $path & '" height="' & $height & '">'
    EndIf
    If FileExists($path) = 0 Then Return ""
    Local $p = StringReplace($path, "\", "/")
    Return '<img src="file:///' & $p & '" height="' & $height & '">'
EndFunc

Func _FindChromium()
    Local $c[4]
    $c[0] = EnvGet("ProgramFiles(x86)") & "\Microsoft\Edge\Application\msedge.exe"
    $c[1] = EnvGet("ProgramFiles") & "\Microsoft\Edge\Application\msedge.exe"
    $c[2] = EnvGet("ProgramFiles(x86)") & "\Google\Chrome\Application\chrome.exe"
    $c[3] = EnvGet("ProgramFiles") & "\Google\Chrome\Application\chrome.exe"
    For $i = 0 To UBound($c) - 1
        If FileExists($c[$i]) Then Return $c[$i]
    Next
    Return ""
EndFunc

Func _ToFileUrl($path)
    Return "file:///" & StringReplace($path, "\", "/")
EndFunc

Func _ConvertImageToBmpForPic($src)
    _GDIPlus_Startup()
    Local $img = _GDIPlus_ImageLoadFromFile($src)
    If @error Or $img = 0 Then
        _GDIPlus_Shutdown()
        Return ""
    EndIf
    Local $out = @TempDir & "\sobre_logo.bmp"
    Local $ok = _GDIPlus_ImageSaveToFile($img, $out)
    _GDIPlus_ImageDispose($img)
    _GDIPlus_Shutdown()
    If $ok And FileExists($out) Then Return $out
    Return ""
EndFunc

Func _PopulateReceiptsList($hLV)
    If $hLV = 0 Then Return
    _GUICtrlListView_DeleteAllItems($hLV)
    Local $cfg = _LoadConfig()
    $gReceiptsDir = $cfg[4]
    If $gReceiptsDir = "" Then $gReceiptsDir = @ScriptDir & "\recibos gerados"
    _EnsureDir($gReceiptsDir)
    _GUICtrlListView_SetExtendedListViewStyle($hLV, BitOR(0x00000020, 0x00000001))
    _GUICtrlListView_SetColumnWidth($hLV, 0, 360)
    _GUICtrlListView_SetColumnWidth($hLV, 1, 180)
    _GUICtrlListView_SetColumnWidth($hLV, 2, 120)
    Local $search = FileFindFirstFile($gReceiptsDir & "\*.pdf")
    If $search <> -1 Then
        While 1
            Local $file = FileFindNextFile($search)
            If @error Then ExitLoop
            Local $p = $gReceiptsDir & "\" & $file
            Local $t = FileGetTime($p, 0, 1)
            Local $sz = FileGetSize($p)
            Local $dt = ""
            If IsArray($t) Then
                $dt = StringFormat("%02d/%02d/%04d %02d:%02d", $t[2], $t[1], $t[0], $t[3], $t[4])
            Else
                Local $m = StringRegExp($file, "(\d{4}-\d{2}-\d{2})", 3)
                If IsArray($m) And UBound($m) > 0 Then $dt = $m[0]
            EndIf
            Local $item = _GUICtrlListView_AddItem($hLV, $file)
            _GUICtrlListView_AddSubItem($hLV, $item, $dt, 1)
            _GUICtrlListView_AddSubItem($hLV, $item, StringFormat("%d KB", Int($sz/1024)), 2)
        WEnd
        FileClose($search)
    EndIf
EndFunc

Func _AboutHtml()
    Local $img = StringReplace($gAboutImageUrl, "[/img]", "")
    $img = StringReplace($img, "`", "")
    Local $h = ""
    $h &= "<!DOCTYPE html>" & @CRLF
    $h &= "<html lang=""pt-BR"">" & @CRLF
    $h &= "<head>" & @CRLF
    $h &= "  <meta charset=""UTF-8"">" & @CRLF
    $h &= "  <meta name=""viewport"" content=""width=device-width, initial-scale=1.0"">" & @CRLF
    $h &= "  <title>Sobre</title>" & @CRLF
    $h &= "  <style>" & @CRLF
    $h &= "  *{margin:0;padding:0;box-sizing:border-box}" & @CRLF
    $h &= "  html,body{height:100%}" & @CRLF
    $h &= "  body{font-family:'Segoe UI',Tahoma,Geneva,Verdana,sans-serif;background:linear-gradient(135deg,#f5f7fa 0%,#c3cfe2 100%);min-height:100%;display:flex;justify-content:center;align-items:center;padding:12px}" & @CRLF
    $h &= "  .container{background:#fff;border-radius:12px;box-shadow:0 8px 28px rgba(0,0,0,.08);padding:24px;max-width:640px;width:100%}" & @CRLF
    $h &= "  .logo-container{text-align:center;margin-bottom:18px}" & @CRLF
    $h &= "  .logo{max-width:140px;height:auto;border-radius:8px;box-shadow:0 4px 12px rgba(0,0,0,.08)}" & @CRLF
    $h &= "  .title{color:#8b5cf6;font-size:28px;font-weight:700;margin-bottom:6px;text-align:center;font-style:italic}" & @CRLF
    $h &= "  .subtitle{color:#6b7280;font-size:14px;text-align:center;margin-bottom:18px;font-style:italic}" & @CRLF
    $h &= "  .info-section{background:#f9fafb;border-radius:8px;padding:18px;margin-top:12px}" & @CRLF
    $h &= "  .info-list{list-style:none}" & @CRLF
    $h &= "  .info-list li{padding:8px 0;color:#374151;font-size:13px;line-height:1.5;border-bottom:1px solid #e5e7eb;display:flex;align-items:flex-start;word-break:break-word}" & @CRLF
    $h &= "  .info-list li:last-child{border-bottom:none}" & @CRLF
    $h &= "  .info-list li::before{content:'•';color:#8b5cf6;font-weight:bold;margin-right:8px;font-size:16px;line-height:1}" & @CRLF
    $h &= "  .highlight{color:#8b5cf6;font-weight:600}" & @CRLF
    $h &= "  .footer{text-align:center;margin-top:18px;padding-top:12px;border-top:2px solid #e5e7eb;color:#6b7280;font-size:12px}" & @CRLF
    $h &= "  @media(max-width:680px){.title{font-size:24px}.subtitle{font-size:13px}.logo{max-width:120px}.container{padding:20px}}" & @CRLF
    $h &= "  @media(max-width:560px){.title{font-size:22px}.subtitle{font-size:12px}.logo{max-width:100px}.info-list li{font-size:12px}}" & @CRLF
    $h &= "  @media(max-width:480px){.title{font-size:20px}.logo{max-width:90px}}" & @CRLF
    $h &= "  </style>" & @CRLF
    $h &= "  <script>" & @CRLF
    $h &= "  (function(){" & @CRLF
    $h &= "    function fit(){try{" & @CRLF
    $h &= "      var w = document.documentElement.clientWidth||document.body.clientWidth||640;" & @CRLF
    $h &= "      var target = 640;" & @CRLF
    $h &= "      var z = w/target; if(z>1) z=1; if(z<0.55) z=0.55; document.body.style.zoom = z; }catch(e){}}" & @CRLF
    $h &= "    if(window.addEventListener){window.addEventListener('load',fit);window.addEventListener('resize',fit);}else{window.attachEvent('onload',fit);window.attachEvent('onresize',fit);}" & @CRLF
    $h &= "  })();" & @CRLF
    $h &= "  </script>" & @CRLF
    $h &= "</head>" & @CRLF
    $h &= "<body>" & @CRLF
    $h &= "  <div class=""container"">" & @CRLF
    $h &= "    <div class=""logo-container"">" & @CRLF
    $h &= "      <img src=""" & $img & """ alt=""Logo"" class=""logo"">" & @CRLF
    $h &= "    </div>" & @CRLF
    $h &= "    <h1 class=""title"">" & _HtmlEncode($gAboutTitle) & "</h1>" & @CRLF
    $h &= "    <p class=""subtitle"">" & _HtmlEncode($gAboutSubtitle) & "</p>" & @CRLF
    $h &= "    <div class=""info-section"">" & @CRLF
    $h &= "      <ul class=""info-list"">" & @CRLF
    $h &= "        <li>" & _HtmlEncode($gAboutBullet1) & "</li>" & @CRLF
    $h &= "        <li>Criptografia <span class=""highlight"">AES-256</span> protege sua senha mestra</li>" & @CRLF
    $h &= "        <li>" & _HtmlEncode($gAboutBullet3) & "</li>" & @CRLF
    $h &= "        <li>Versão: <span class=""highlight"">" & _HtmlEncode($gAboutVersion) & "</span></li>" & @CRLF
    $h &= "        <li>" & _HtmlEncode($gAboutCopyright) & "</li>" & @CRLF
    $h &= "      </ul>" & @CRLF
    $h &= "    </div>" & @CRLF
    $h &= "    <div class=""footer""><p>Recibo Inteligente - Sistema seguro e eficiente</p></div>" & @CRLF
    $h &= "  </div>" & @CRLF
    $h &= "</body>" & @CRLF
    $h &= "</html>" & @CRLF
    Return $h
EndFunc

Func _SetAboutHtml($oWB)
    If IsObj($oWB) = 0 Then Return
    Local $html = _AboutHtml()
    $oWB.Navigate("about:blank")
    While $oWB.ReadyState <> 4
        Sleep(10)
    WEnd
    $oWB.Document.Open("text/html", "replace")
    $oWB.Document.Write($html)
    $oWB.Document.Close()
EndFunc

Func _VersionNormalize($s)
    $s = StringLower($s)
    $s = StringRegExpReplace($s, "^[v]", "")
    $s = StringRegExpReplace($s, "[^0-9\.]", "")
    Local $parts = StringSplit($s, ".", 2)
    Return $parts
EndFunc

Func _VersionCompare($a, $b)
    Local $pa = _VersionNormalize($a)
    Local $pb = _VersionNormalize($b)
    Local $n = UBound($pa)
    If UBound($pb) > $n Then $n = UBound($pb)
    For $i = 0 To $n - 1
        Local $va = 0, $vb = 0
        If $i < UBound($pa) Then $va = Number($pa[$i])
        If $i < UBound($pb) Then $vb = Number($pb[$i])
        If $va > $vb Then Return 1
        If $va < $vb Then Return -1
    Next
    Return 0
EndFunc

Func _CurrentVersionTag()
    Local $m = StringRegExp($gAboutVersion, "v?\d+(?:\.\d+)*", 1)
    If IsArray($m) And UBound($m) > 0 Then
        Local $v = $m[0]
        If StringLeft($v, 1) <> "v" Then $v = "v" & $v
        Return $v
    EndIf
    Return "v0.0.0"
EndFunc

Func _CheckForUpdates()
    If $gGithubRepo = "" Or StringInStr($gGithubRepo, "/") = 0 Then
        MsgBox(48, "Atualizações", "Configure o repositório GitHub em gGithubRepo (formato owner/repo).")
        Return
    EndIf
    Local $url = "https://api.github.com/repos/" & $gGithubRepo & "/releases/latest"
    Local $http = ObjCreate("WinHttp.WinHttpRequest.5.1")
    $http.Open("GET", $url, False)
    $http.SetRequestHeader("User-Agent", "Recibo-Inteligente")
    $http.SetRequestHeader("Accept", "application/vnd.github+json")
    $http.Send()
    Local $resp = ""
    If @error Then
        MsgBox(16, "Atualizações", "Falha ao consultar o servidor.")
        Return
    EndIf
    $resp = $http.ResponseText
    Local $tagMatch = StringRegExp($resp, '"tag_name"\s*:\s*"([^"]+)"', 1)
    Local $urlMatch = StringRegExp($resp, '"html_url"\s*:\s*"([^"]+)"', 1)
    Local $assetMatch = StringRegExp($resp, '"browser_download_url"\s*:\s*"([^"]+)"', 3)
    Local $tag = "", $html = ""
    If IsArray($tagMatch) And UBound($tagMatch) > 0 Then $tag = $tagMatch[0]
    If IsArray($urlMatch) And UBound($urlMatch) > 0 Then $html = $urlMatch[0]
    If $tag = "" Then
        MsgBox(48, "Atualizações", "Não foi possível obter a versão mais recente.")
        Return
    EndIf
    Local $current = _CurrentVersionTag()
    Local $cmp = _VersionCompare($tag, $current)
    If $cmp = 1 Then
        Local $msg = "Nova versão: " & $tag & @CRLF & "Versão atual: " & $current & @CRLF & @CRLF & "Atualizar agora?"
        Local $ans = MsgBox(36, "Atualizações", $msg)
        If $ans = 6 Then
            Local $dl = ""
            If IsArray($assetMatch) And UBound($assetMatch) > 0 Then $dl = $assetMatch[0]
            If $dl = "" Then
                If $html = "" Then $html = "https://github.com/" & $gGithubRepo & "/releases/latest"
                ShellExecute($html)
                Return
            EndIf
            Local $name = StringRegExpReplace($dl, ".*\/", "")
            If $name = "" Then $name = "update-" & $tag & ".exe"
            Local $dest = @TempDir & "\" & $name
            InetGet($dl, $dest, 1, 0)
            If FileExists($dest) Then ShellExecute($dest)
        EndIf
    Else
        Local $msgOk = "Você já está na versão mais recente (" & $current & ")." & @CRLF & @CRLF & "Atualizar mesmo assim?"
        Local $ansOk = MsgBox(36, "Atualizações", $msgOk)
        If $ansOk = 6 Then
            Local $dl2 = ""
            If IsArray($assetMatch) And UBound($assetMatch) > 0 Then $dl2 = $assetMatch[0]
            If $dl2 = "" Then
                If $html = "" Then $html = "https://github.com/" & $gGithubRepo & "/releases/latest"
                ShellExecute($html)
                Return
            EndIf
            Local $name2 = StringRegExpReplace($dl2, ".*\/", "")
            If $name2 = "" Then $name2 = "update-" & $tag & ".exe"
            Local $dest2 = @TempDir & "\" & $name2
            InetGet($dl2, $dest2, 1, 0)
            If FileExists($dest2) Then ShellExecute($dest2)
        EndIf
    EndIf
EndFunc

Func _TemplateHtml()
    Local $h = ""
    $h &= "<html>" & @CRLF
    $h &= "<head>" & @CRLF
    $h &= "<meta charset=""utf-8"">" & @CRLF
    $h &= "<style>" & @CRLF
    $h &= "  *{box-sizing:border-box}" & @CRLF
    $h &= "  body{font-family:Arial,Helvetica,sans-serif;margin:6mm;color:#1a202c;background:#ffffff}" & @CRLF
    $h &= "  .sheet{max-width:140mm;margin:0 auto}" & @CRLF
    $h &= "  .copy{border:1px solid #e5e9f2;border-radius:10px;padding:12px 14px;margin-bottom:12px;box-shadow:0 2px 6px rgba(17,24,39,0.05)}" & @CRLF
    $h &= "  .top{display:flex;justify-content:space-between;align-items:center;border-bottom:2px solid #eef2f7;padding-bottom:12px;margin-bottom:14px}" & @CRLF
    $h &= "  .brand{display:flex;align-items:center;gap:12px}" & @CRLF
    $h &= "  .title{font-size:20px;font-weight:800;letter-spacing:.3px;color:#0f172a}" & @CRLF
    $h &= "  .via{font-size:12px;font-weight:700;color:#2563eb;background:#eaf2ff;padding:6px 10px;border-radius:999px}" & @CRLF
    $h &= "  .meta{text-align:right;color:#64748b;font-size:11px}" & @CRLF
    $h &= "  .card{display:flex;flex-direction:column;gap:8px}" & @CRLF
    $h &= "  .row{display:flex;gap:18px}" & @CRLF
    $h &= "  .col{flex:1}" & @CRLF
    $h &= "  .label{font-size:12px;color:#64748b;margin-bottom:4px}" & @CRLF
    $h &= "  .value{font-size:14px;color:#0f172a}" & @CRLF
    $h &= "  .valor{font-size:16px;font-weight:800;color:#111827}" & @CRLF
    $h &= "  .sig{display:flex;gap:18px;margin-top:18px}" & @CRLF
    $h &= "  .sigcol{flex:1}" & @CRLF
    $h &= "  .sigline{border-top:1px dashed #cbd5e1;height:0;margin-top:22px}" & @CRLF
    $h &= "  .siglabel{font-size:11px;color:#64748b;margin-top:8px}" & @CRLF
    $h &= "  .footer{margin-top:18px;font-size:11px;color:#94a3b8;text-align:center}" & @CRLF
    $h &= "  .cutline{display:flex;align-items:center;gap:8px;justify-content:center;margin:8px 0 18px;color:#64748b;font-size:12px}" & @CRLF
    $h &= "  .cutline .dash{flex:1;border-top:1px dashed #cbd5e1}" & @CRLF
    $h &= "</style>" & @CRLF
    $h &= "</head>" & @CRLF
    $h &= "<body>" & @CRLF
    $h &= "{{watermark}}" & @CRLF
    $h &= "<div class=""sheet"">" & @CRLF
    $h &= "  <div class=""copy"">" & @CRLF
    $h &= "    <div class=""top"">" & @CRLF
    $h &= "      <div class=""brand"">" & @CRLF
    $h &= "        {{logo}}" & @CRLF
    $h &= "        <div class=""title"">RECIBO</div>" & @CRLF
    $h &= "      </div>" & @CRLF
    $h &= "      <div style=""display:flex;align-items:center;gap:10px"">" & @CRLF
    $h &= "        <div class=""via"">Via do Cliente</div>" & @CRLF
    $h &= "        <div class=""meta"">" & @CRLF
    $h &= "          <div>Nº {{numero}}</div>" & @CRLF
    $h &= "          <div>Valor em R$ {{valor}}</div>" & @CRLF
    $h &= "        </div>" & @CRLF
    $h &= "      </div>" & @CRLF
    $h &= "    </div>" & @CRLF
    $h &= "    <div style=""border:2px solid #cbd5e1;border-radius:8px;padding:10px"">" & @CRLF
    $h &= "      <div style=""margin:6px 0"">Recebi(emos) de <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{cliente}}</span></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">a importância de <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{valor_extenso}}</span></div>" & @CRLF
    $h &= "      <div style=""border-bottom:1px solid #cbd5e1;height:16px;margin:8px 0""></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">referente a <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{descricao}}</span>, pago em via <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{forma_pagamento}}</span></div>" & @CRLF
    $h &= "      <div style=""border-bottom:1px solid #cbd5e1;height:16px;margin:8px 0""></div>" & @CRLF
    $h &= "    </div>" & @CRLF
    $h &= "    <div style=""border:2px solid #cbd5e1;border-radius:8px;padding:10px;margin-top:10px"">" & @CRLF
    $h &= "      <div style=""margin:6px 0""><span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{cidade_uf}}</span>, <span style=""border-bottom:1px solid #cbd5e1;padding:0 18px"">{{dia}}</span> de <span style=""border-bottom:1px solid #cbd5e1;padding:0 18px"">{{mes_nome}}</span> de <span style=""border-bottom:1px solid #cbd5e1;padding:0 18px"">{{ano}}</span></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">Endereço: <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{empresa_endereco}}</span></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">Assinatura <span style=""border-bottom:1px solid #cbd5e1;padding:0 160px""></span></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">CPF/CNPJ: <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{empresa_doc}}</span></div>" & @CRLF
    $h &= "    </div>" & @CRLF
    $h &= "    <div class=""footer"">{{empresa_nome}} • Documento gerado automaticamente</div>" & @CRLF
    $h &= "  </div>" & @CRLF
    $h &= "" & @CRLF
    $h &= "  <div class=""cutline"">" & @CRLF
    $h &= "    <div class=""dash""></div>" & @CRLF
    $h &= "    <div>✂️ Corte aqui</div>" & @CRLF
    $h &= "    <div class=""dash""></div>" & @CRLF
    $h &= "  </div>" & @CRLF
    $h &= "" & @CRLF
    $h &= "  <div class=""copy"">" & @CRLF
    $h &= "    <div class=""top"">" & @CRLF
    $h &= "      <div class=""brand"">" & @CRLF
    $h &= "        {{logo}}" & @CRLF
    $h &= "        <div class=""title"">RECIBO</div>" & @CRLF
    $h &= "      </div>" & @CRLF
    $h &= "      <div style=""display:flex;align-items:center;gap:10px"">" & @CRLF
    $h &= "        <div class=""via"">Via da Empresa</div>" & @CRLF
    $h &= "        <div class=""meta"">" & @CRLF
    $h &= "          <div>Nº {{numero}}</div>" & @CRLF
    $h &= "          <div>Valor em R$ {{valor}}</div>" & @CRLF
    $h &= "        </div>" & @CRLF
    $h &= "      </div>" & @CRLF
    $h &= "    </div>" & @CRLF
    $h &= "    <div style=""border:2px solid #cbd5e1;border-radius:8px;padding:10px"">" & @CRLF
    $h &= "      <div style=""margin:6px 0"">Recebi(emos) de <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{cliente}}</span></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">a importância de <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{valor_extenso}}</span></div>" & @CRLF
    $h &= "      <div style=""border-bottom:1px solid #cbd5e1;height:16px;margin:8px 0""></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">referente a <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{descricao}}</span>, pago em via <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{forma_pagamento}}</span></div>" & @CRLF
    $h &= "      <div style=""border-bottom:1px solid #cbd5e1;height:16px;margin:8px 0""></div>" & @CRLF
    $h &= "    </div>" & @CRLF
    $h &= "    <div style=""border:2px solid #cbd5e1;border-radius:8px;padding:10px;margin-top:10px"">" & @CRLF
    $h &= "      <div style=""margin:6px 0""><span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{cidade_uf}}</span>, <span style=""border-bottom:1px solid #cbd5e1;padding:0 18px"">{{dia}}</span> de <span style=""border-bottom:1px solid #cbd5e1;padding:0 18px"">{{mes_nome}}</span> de <span style=""border-bottom:1px solid #cbd5e1;padding:0 18px"">{{ano}}</span></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">Endereço: <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{empresa_endereco}}</span></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">Assinatura <span style=""border-bottom:1px solid #cbd5e1;padding:0 160px""></span></div>" & @CRLF
    $h &= "      <div style=""margin:6px 0"">CPF/CNPJ: <span style=""border-bottom:1px solid #cbd5e1;padding:0 6px"">{{empresa_doc}}</span></div>" & @CRLF
    $h &= "    </div>" & @CRLF
    $h &= "    <div class=""footer"">{{empresa_nome}} • Documento para arquivo interno</div>" & @CRLF
    $h &= "  </div>" & @CRLF
    $h &= "</div>" & @CRLF
    $h &= "</body>" & @CRLF
    $h &= "</html>"
    Return $h
EndFunc

Func _HttpGetUtf8($url)
    Local $bin = InetRead($url, 1)
    If @error Then Return ""
    If IsBinary($bin) = 0 Then Return ""
    Return BinaryToString($bin, 4)
EndFunc

 

Func _JsonEscape($s)
    If Not IsString($s) Then $s = String($s)
    $s = StringReplace($s, "\", "\\")
    $s = StringReplace($s, '"', '\"')
    $s = StringReplace($s, @CRLF, "\n")
    $s = StringReplace($s, @LF, "\n")
    $s = StringReplace($s, @CR, "\n")
    Return $s
EndFunc

Func _URIDecode($s)
    Local $out = ""
    Local $i = 1
    While $i <= StringLen($s)
        Local $ch = StringMid($s, $i, 1)
        If $ch = "+" Then
            $out &= " "
            $i += 1
        ElseIf $ch = "%" And $i + 2 <= StringLen($s) Then
            Local $hex = StringMid($s, $i + 1, 2)
            $out &= Chr(Dec("0x" & $hex))
            $i += 3
        Else
            $out &= $ch
            $i += 1
        EndIf
    WEnd
    Return $out
EndFunc

Func _ParseQuery($qs)
    Local $pairs = StringSplit($qs, "&", 2)
    Local $dict = ObjCreate("Scripting.Dictionary")
    For $i = 0 To UBound($pairs) - 1
        Local $kv = StringSplit($pairs[$i], "=", 2)
        If UBound($kv) >= 1 Then
            Local $k = _URIDecode($kv[0])
            Local $v = ""
            If UBound($kv) >= 2 Then $v = _URIDecode($kv[1])
            If Not $dict.Exists($k) Then $dict.Add($k, $v)
        EndIf
    Next
    Return $dict
EndFunc

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

 

Func _JsonGet($json, $key)
    Local $re = '(?i)"' & $key & '"\s*:\s*"(.*?)"'
    Local $m = StringRegExp($json, $re, 3)
    If @error Or UBound($m) = 0 Then Return ""
    Return $m[0]
EndFunc

Func _Utf8RepairIfNeeded($s)
    If StringRegExp($s, "[ÃÂâï]") Then
        Local $b = StringToBinary($s, 1)
        Local $t = BinaryToString($b, 4)
        Return $t
    EndIf
    Return $s
EndFunc

Func _ViaCEPFetch($cep)
    Local $digits = StringRegExpReplace($cep, "[^\d]", "")
    If StringLen($digits) <> 8 Then Return SetError(1, 0, 0)
    Local $url = "https://viacep.com.br/ws/" & $digits & "/json/"
    Local $json = _HttpGetUtf8($url)
    If $json = "" Then Return SetError(2, 0, 0)
    If StringInStr($json, '"erro"') Then Return SetError(3, 0, 0)
    Local $logradouro = _JsonGet($json, "logradouro")
    Local $bairro = _JsonGet($json, "bairro")
    Local $localidade = _JsonGet($json, "localidade")
    Local $uf = _JsonGet($json, "uf")
    Local $cepMask = _JsonGet($json, "cep")
    Local $complemento = _JsonGet($json, "complemento")
    $logradouro = _Utf8RepairIfNeeded($logradouro)
    $bairro = _Utf8RepairIfNeeded($bairro)
    $localidade = _Utf8RepairIfNeeded($localidade)
    $uf = _Utf8RepairIfNeeded($uf)
    $complemento = _Utf8RepairIfNeeded($complemento)
    Local $addr = ""
    If $logradouro <> "" Then $addr = $logradouro
    If $complemento <> "" Then
        If $addr <> "" Then $addr &= " - "
        $addr &= $complemento
    EndIf
    If $bairro <> "" Then
        If $addr <> "" Then $addr &= ", "
        $addr &= $bairro
    EndIf
    If $localidade <> "" Or $uf <> "" Then
        If $addr <> "" Then $addr &= " - "
        $addr &= $localidade
        If $uf <> "" Then $addr &= "/" & $uf
    EndIf
    If $cepMask <> "" Then
        If $addr <> "" Then $addr &= ", "
        $addr &= "CEP " & $cepMask
    EndIf
    Local $out[2]
    $out[0] = $addr
    $out[1] = $localidade & "/" & $uf
    Return $out
EndFunc

Func _KeepOnlyFirstCopy($html)
    Local $needle = '<div class="cutline"'
    Local $pos = StringInStr($html, $needle, 2)
    If $pos > 0 Then
        Local $before = StringLeft($html, $pos - 1)
        Return $before & @CRLF & '</div>' & @CRLF & '</body>' & @CRLF & '</html>'
    EndIf
    Return $html
EndFunc

Func _FetchCNPJNome($cnpj)
    Local $digits = StringRegExpReplace($cnpj, "[^\d]", "")
    If StringLen($digits) <> 14 Then Return SetError(1, 0, "")
    Local $url = "https://brasilapi.com.br/api/cnpj/v1/" & $digits
    Local $json = _HttpGetUtf8($url)
    If $json = "" Then Return SetError(2, 0, "")
    If StringInStr($json, '"message"') And StringInStr($json, '"type"') Then Return SetError(3, 0, "")
    Local $nome = _JsonGet($json, "razao_social")
    If $nome = "" Then $nome = _JsonGet($json, "nome_fantasia")
    If $nome = "" Then $nome = _JsonGet($json, "nome")
    If $nome = "" Then Return SetError(4, 0, "")
    Return _Utf8RepairIfNeeded($nome)
EndFunc

Func _ShowSplashAscii()
    Local $txt = _
        " ██████╗ ██╗         ███████╗████████╗██╗   ██╗██████╗ ██╗ ██████╗ " & @CRLF & _
        " ██╔══██╗██║         ██╔════╝╚══██╔══╝██║   ██║██╔══██╗██║██╔═══██╗" & @CRLF & _
        " ██████╔╝██║         ███████╗   ██║   ██║   ██║██║  ██║██║██║   ██║" & @CRLF & _
        " ██╔══██╗██║         ╚════██║   ██║   ██║   ██║██║  ██║██║██║   ██║" & @CRLF & _
        " ██║  ██║███████╗    ███████║   ██║   ╚██████╔╝██████╔╝██║╚██████╔╝" & @CRLF & _
        " ╚═╝  ╚═╝╚══════╝    ╚══════╝   ╚═╝    ╚═════╝ ╚═════╝ ╚═╝ ╚═════╝"
    Local $w = 950
    Local $h = 190
    Local $gui = GUICreate("Recibo", $w, $h, -1, -1, $WS_POPUP, BitOR($WS_EX_TOPMOST, $WS_EX_TOOLWINDOW))
    Local $lbl = GUICtrlCreateLabel($txt, 10, 10, $w - 20, $h - 20)
    GUICtrlSetFont($lbl, 10, 700, 0, "Consolas")
    GUISetState(@SW_SHOW)
    Sleep(1200)
    GUIDelete($gui)
EndFunc

Func _EnsureDir($path)
    If FileExists($path) Then Return 1
    Return DirCreate($path)
EndFunc

Func _SafeFileName($name)
    Return StringRegExpReplace($name, "[\\/:*?""<>|]", "_")
EndFunc

Func _UniquePath($path)
    If FileExists($path) = 0 Then Return $path
    Local $dot = StringInStr($path, ".", 0, -1)
    Local $base = $path
    Local $ext = ""
    If $dot > 0 Then
        $base = StringLeft($path, $dot - 1)
        $ext = StringMid($path, $dot)
    EndIf
    Local $i = 1
    Local $p = ""
    Do
        $p = $base & " (" & $i & ")" & $ext
        $i += 1
    Until FileExists($p) = 0
    Return $p
EndFunc

Func _ConfigFile()
    Return @ScriptDir & "\configurações\config.data"
EndFunc

Func _LegacyConfigFile()
    Return @ScriptDir & "\configurações\app.ini"
EndFunc

Func _NewestConfigPath()
    Local $new = _ConfigFile()
    Local $old = _LegacyConfigFile()
    If FileExists($new) = 0 And FileExists($old) = 1 Then Return $old
    If FileExists($new) = 1 And FileExists($old) = 0 Then Return $new
    If FileExists($new) = 0 And FileExists($old) = 0 Then Return $new
    Local $tNew = FileGetTime($new, 0, 1)
    Local $tOld = FileGetTime($old, 0, 1)
    If IsArray($tNew) And IsArray($tOld) Then
        Local $sNew = $tNew[0] & $tNew[1] & $tNew[2] & $tNew[3] & $tNew[4] & $tNew[5]
        Local $sOld = $tOld[0] & $tOld[1] & $tOld[2] & $tOld[3] & $tOld[4] & $tOld[5]
        If Number($sOld) > Number($sNew) Then Return $old
    EndIf
    Return $new
EndFunc

Func _LoadConfig()
    Local $f = _NewestConfigPath()
    If FileExists($f) = 0 Then
        Local $dir = @ScriptDir & "\configurações"
        _EnsureDir($dir)
        FileWrite($f, "")
    EndIf
    Local $cfg[8]
    $cfg[0] = _Utf8RepairIfNeeded(IniRead($f, "empresa", "nome", "Minha Empresa LTDA"))
    $cfg[1] = _Utf8RepairIfNeeded(IniRead($f, "empresa", "doc", ""))
    $cfg[2] = _Utf8RepairIfNeeded(IniRead($f, "empresa", "endereco", ""))
    $cfg[3] = _Utf8RepairIfNeeded(IniRead($f, "empresa", "cidade_uf", ""))
    $cfg[4] = IniRead($f, "app", "recibos_dir", @ScriptDir & "\recibos gerados")
    $cfg[5] = IniRead($f, "app", "logo_path", "")
    $cfg[6] = Number(IniRead($f, "app", "watermark_default", "0"))
    $cfg[7] = Number(IniRead($f, "app", "allow_manual_num", "0"))
    Return $cfg
EndFunc

Func _SaveConfig($nome, $doc, $endereco, $cidadeUF, $recDir, $logoPath, $wm, $allowManual)
    Local $dir = @ScriptDir & "\configurações"
    _EnsureDir($dir)
    Local $logoFinal = $logoPath
    Local $f1 = _ConfigFile()
    Local $f2 = _LegacyConfigFile()
    IniWrite($f1, "empresa", "nome", $nome)
    IniWrite($f1, "empresa", "doc", $doc)
    IniWrite($f1, "empresa", "endereco", $endereco)
    IniWrite($f1, "empresa", "cidade_uf", $cidadeUF)
    IniWrite($f1, "app", "recibos_dir", $recDir)
    IniWrite($f1, "app", "logo_path", $logoFinal)
    IniWrite($f1, "app", "watermark_default", $wm)
    IniWrite($f1, "app", "allow_manual_num", $allowManual)
    IniWrite($f2, "empresa", "nome", $nome)
    IniWrite($f2, "empresa", "doc", $doc)
    IniWrite($f2, "empresa", "endereco", $endereco)
    IniWrite($f2, "empresa", "cidade_uf", $cidadeUF)
    IniWrite($f2, "app", "recibos_dir", $recDir)
    IniWrite($f2, "app", "logo_path", $logoFinal)
    IniWrite($f2, "app", "watermark_default", $wm)
    IniWrite($f2, "app", "allow_manual_num", $allowManual)
EndFunc

Func _ScanLastSeqFromFiles()
    Local $f = _NewestConfigPath()
    Local $dir = IniRead($f, "app", "recibos_dir", @ScriptDir & "\recibos gerados")
    If $dir = "" Then $dir = @ScriptDir & "\recibos gerados"
    Local $h = FileFindFirstFile($dir & "\recibo_*.pdf")
    If $h = -1 Then Return 0
    Local $max = 0
    While 1
        Local $file = FileFindNextFile($h)
        If @error Then ExitLoop
        Local $m = StringRegExp($file, "(?i)^recibo_(\d{4})-(\d{4})_", 3)
        If IsArray($m) And UBound($m) >= 2 Then
            If Number($m[0]) = @YEAR Then
                Local $seq = Number($m[1])
                If $seq > $max Then $max = $seq
            EndIf
        EndIf
    WEnd
    FileClose($h)
    Return $max
EndFunc

Func _NextNumero()
    Local $f = _NewestConfigPath()
    Local $lastYear = IniRead($f, "app", "last_year", "")
    Local $lastSeq = Number(IniRead($f, "app", "last_seq", "0"))
    If $lastYear = "" And $lastSeq = 0 Then
        $lastSeq = _ScanLastSeqFromFiles()
        $lastYear = @YEAR
    EndIf
    Local $seq = 1
    If Number($lastYear) = @YEAR Then
        $seq = $lastSeq + 1
    EndIf
    Return StringFormat("%04d-%04d", @YEAR, $seq)
EndFunc

Func _SaveLastNumero($numero)
    Local $parts = StringSplit($numero, "-", 2)
    If UBound($parts) < 2 Then Return 0
    Local $year = Number($parts[0])
    Local $seq = Number($parts[1])
    If $year = 0 Or $seq = 0 Then Return 0
    Local $f1 = _ConfigFile()
    Local $f2 = _LegacyConfigFile()
    IniWrite($f1, "app", "last_year", $year)
    IniWrite($f1, "app", "last_seq", $seq)
    IniWrite($f2, "app", "last_year", $year)
    IniWrite($f2, "app", "last_seq", $seq)
    Return 1
EndFunc

Global $gReceiptsDir = ""
Global $gLV = 0

Func _ShowConfigDialog()
    Local $cfg = _LoadConfig()
    Local $g = GUICreate("Configurações", 640, 360)
    GUICtrlCreateLabel("Empresa", 20, 20, 120, 20)
    Local $inNome = GUICtrlCreateInput($cfg[0], 140, 18, 450, 24)
    GUICtrlCreateLabel("CPF/CNPJ", 20, 60, 120, 20)
    Local $inDoc = GUICtrlCreateInput($cfg[1], 140, 58, 180, 24)
    Local $btnCNPJ = GUICtrlCreateButton("Buscar CNPJ", 330, 58, 100, 24)
    GUICtrlCreateLabel("CEP", 20, 100, 40, 20)
    Local $inCEP = GUICtrlCreateInput("", 140, 98, 120, 24)
    Local $btnCEP = GUICtrlCreateButton("Buscar CEP", 270, 98, 100, 24)
    GUICtrlCreateLabel("Cidade/UF", 380, 100, 120, 20)
    Local $inCidade = GUICtrlCreateInput($cfg[3], 470, 98, 120, 24)
    GUICtrlCreateLabel("Endereço", 20, 140, 120, 20)
    Local $inEnd = GUICtrlCreateInput($cfg[2], 140, 138, 450, 24)
    GUICtrlCreateLabel("Logo", 20, 180, 120, 20)
    Local $inLogo = GUICtrlCreateInput($cfg[5], 140, 178, 360, 24)
    Local $btnLogo = GUICtrlCreateButton("...", 510, 178, 30, 24)
    GUICtrlCreateLabel("Pasta Recibos", 20, 220, 120, 20)
    Local $inRecDir = GUICtrlCreateInput($cfg[4], 140, 218, 360, 24)
    Local $btnRec = GUICtrlCreateButton("...", 510, 218, 30, 24)
    Local $chkWM = GUICtrlCreateCheckbox("Marca d'água padrão", 140, 254, 200, 24)
    If $cfg[6] = 1 Then GUICtrlSetState($chkWM, $GUI_CHECKED)
    Local $chkManualNum = GUICtrlCreateCheckbox("Permitir alterar número manualmente", 350, 254, 250, 24)
    If $cfg[7] = 1 Then GUICtrlSetState($chkManualNum, $GUI_CHECKED)
    Local $btnSalvar = GUICtrlCreateButton("Salvar", 440, 280, 80, 28)
    Local $btnFechar = GUICtrlCreateButton("Fechar", 530, 280, 80, 28)
    GUISetState(@SW_SHOW, $g)
    While 1
        Local $m = GUIGetMsg()
        If $m = $GUI_EVENT_CLOSE Or $m = $btnFechar Then
            ExitLoop
        ElseIf $m = $btnCNPJ Then
            Local $doc = GUICtrlRead($inDoc)
            Local $nome = _FetchCNPJNome($doc)
            If @error Or $nome = "" Then
                MsgBox(16, "CNPJ", "Não foi possível obter o nome da empresa. Verifique o CNPJ.")
            Else
                GUICtrlSetData($inNome, $nome)
            EndIf
        ElseIf $m = $btnCEP Then
            Local $cepVal = GUICtrlRead($inCEP)
            Local $r = _ViaCEPFetch($cepVal)
            If @error Then
                MsgBox(16, "CEP", "Não foi possível obter o endereço. Verifique o CEP.")
            Else
                Local $addr = $r[0]
                Local $cityUF = $r[1]
                If $addr <> "" Then GUICtrlSetData($inEnd, $addr)
                If $cityUF <> "/" Then GUICtrlSetData($inCidade, $cityUF)
            EndIf
        ElseIf $m = $btnLogo Then
            Local $p = FileOpenDialog("Logo", @ScriptDir, "Imagens (*.png;*.jpg;*.jpeg;*.gif)|Todos (*.*)", 1)
            If @error = 0 And $p <> "" Then GUICtrlSetData($inLogo, $p)
        ElseIf $m = $btnRec Then
            Local $d = FileSelectFolder("Pasta para salvar recibos", "", 1, GUICtrlRead($inRecDir))
            If @error = 0 And $d <> "" Then GUICtrlSetData($inRecDir, $d)
        ElseIf $m = $btnSalvar Then
            Local $nome = GUICtrlRead($inNome)
            Local $doc = GUICtrlRead($inDoc)
            Local $cid = GUICtrlRead($inCidade)
            Local $end = GUICtrlRead($inEnd)
            Local $logo = GUICtrlRead($inLogo)
            Local $dir = GUICtrlRead($inRecDir)
            If $dir = "" Then $dir = @ScriptDir & "\recibos gerados"
            _EnsureDir($dir)
            Local $wm = 0
            If BitAND(GUICtrlRead($chkWM), $GUI_CHECKED) Then $wm = 1
            Local $allowManual = 0
            If BitAND(GUICtrlRead($chkManualNum), $GUI_CHECKED) Then $allowManual = 1
            _SaveConfig($nome, $doc, $end, $cid, $dir, $logo, $wm, $allowManual)
            MsgBox(64, "Configurações", "Salvo.")
        EndIf
    WEnd
    GUIDelete($g)
EndFunc

Func WM_NOTIFY($hWnd, $iMsg, $wParam, $lParam)
    Local $tNMHDR = DllStructCreate("struct;hwnd hWndFrom;uint_ptr idFrom;int code;endstruct", $lParam)
    Local $code = DllStructGetData($tNMHDR, "code")
    Local $hFrom = DllStructGetData($tNMHDR, "hWndFrom")
    If $hFrom = $gLV And ($code = -3 Or $code = -114) Then
        Local $idx = _GUICtrlListView_GetSelectionMark($gLV)
        If $idx = -1 Then $idx = _GUICtrlListView_GetNextItem($gLV, -1, 0x0002)
        If $idx <> -1 Then
            Local $name = _GUICtrlListView_GetItemText($gLV, $idx)
            If $name <> "" Then ShellExecute($gReceiptsDir & "\" & $name)
        EndIf
    EndIf
    Return $GUI_RUNDEFMSG
EndFunc

Func _ShowReceiptsDialog()
    Local $cfg = _LoadConfig()
    $gReceiptsDir = $cfg[4]
    If $gReceiptsDir = "" Then $gReceiptsDir = @ScriptDir & "\recibos gerados"
    _EnsureDir($gReceiptsDir)
    Local $g = GUICreate("Recibos Gerados", 720, 420)
    Local $lvID = GUICtrlCreateListView("Nome|Data|Tamanho", 10, 10, 700, 360)
    $gLV = GUICtrlGetHandle($lvID)
    GUIRegisterMsg($WM_NOTIFY, "WM_NOTIFY")
    Local $hLV = $gLV
    _GUICtrlListView_SetExtendedListViewStyle($hLV, BitOR(0x00000020, 0x00000001))
    _GUICtrlListView_SetColumnWidth($hLV, 0, 360)
    _GUICtrlListView_SetColumnWidth($hLV, 1, 180)
    _GUICtrlListView_SetColumnWidth($hLV, 2, 120)
    Local $search = FileFindFirstFile($gReceiptsDir & "\*.pdf")
    If $search <> -1 Then
        While 1
            Local $file = FileFindNextFile($search)
            If @error Then ExitLoop
            Local $p = $gReceiptsDir & "\" & $file
            Local $t = FileGetTime($p, 0, 1)
            Local $sz = FileGetSize($p)
            Local $dt = ""
            If IsArray($t) Then
                $dt = StringFormat("%02d/%02d/%04d %02d:%02d", $t[2], $t[1], $t[0], $t[3], $t[4])
            Else
                Local $m = StringRegExp($file, "(\d{4}-\d{2}-\d{2})", 3)
                If IsArray($m) And UBound($m) > 0 Then $dt = $m[0]
            EndIf
            Local $item = _GUICtrlListView_AddItem($hLV, $file)
            _GUICtrlListView_AddSubItem($hLV, $item, $dt, 1)
            _GUICtrlListView_AddSubItem($hLV, $item, StringFormat("%d KB", Int($sz/1024)), 2)
        WEnd
        FileClose($search)
    EndIf
    Local $btnAbrir = GUICtrlCreateButton("Abrir", 520, 380, 90, 28)
    Local $btnFechar = GUICtrlCreateButton("Fechar", 620, 380, 90, 28)
    GUISetState(@SW_SHOW, $g)
    While 1
        Local $m = GUIGetMsg()
        If $m = $GUI_EVENT_CLOSE Or $m = $btnFechar Then
            ExitLoop
        ElseIf $m = $btnAbrir Then
            Local $idx = _GUICtrlListView_GetSelectionMark($gLV)
            If $idx = -1 Then $idx = _GUICtrlListView_GetNextItem($gLV, -1, 0x0002)
            If $idx <> -1 Then
                Local $name = _GUICtrlListView_GetItemText($gLV, $idx)
                If $name <> "" Then ShellExecute($gReceiptsDir & "\" & $name)
            EndIf
        EndIf
    WEnd
    GUIDelete($g)
EndFunc

Global $tpl = _TemplateHtml()

_ShowSplashAscii()

Local $meses[12] = ["janeiro","fevereiro","março","abril","maio","junho","julho","agosto","setembro","outubro","novembro","dezembro"]

Global $gAboutImageUrl = "https://i.imgur.com/LItUiq4.png[/img]"
Global $gAboutTitle = "Recibo Inteligente"
Global $gAboutSubtitle = "Sistema de recibo inteligente"
Global $gAboutBullet1 = "Todos os dados são armazenados localmente"
Global $gAboutBullet2 = "Criptografia AES-256 protege sua senha mestra"
Global $gAboutBullet3 = "Desenvolvido por: Rick Leles / RL STUDIO"
Global $gAboutVersion = "v1.0.3 • ALPHA"
Global $gAboutCopyright = "© 2025 - 2026 RL STUDIO — Todos os direitos reservados"
Global $gGithubRepo = "fleles324/recibo-inteligente"

Local $baseDir = @ScriptDir
_EnsureDir($baseDir & "\configurações")
_EnsureDir($baseDir & "\recibos gerados")

Local $w = 680
Local $h = 470
GUICreate("Dados do Recibo", $w, $h)
Local $tabMain = GUICtrlCreateTab(10, 5, $w - 20, 28)
GUICtrlCreateTabItem("RECIBOS")
GUICtrlCreateLabel("Número", 20, 40, 120, 20)
Local $inpNumero = GUICtrlCreateInput("", 140, 38, 160, 24)
GUICtrlCreateLabel("Valor (R$)", 340, 40, 120, 20)
Local $inpValor = GUICtrlCreateInput("", 430, 38, 120, 24, BitOR($ES_AUTOHSCROLL, $ES_RIGHT))
GUICtrlCreateLabel("Cliente", 20, 80, 120, 20)
Local $inpCliente = GUICtrlCreateInput("", 140, 78, 410, 24)
GUICtrlCreateLabel("Descrição", 20, 120, 120, 20)
Local $inpDescricao = GUICtrlCreateInput("", 140, 118, 410, 24)
GUICtrlCreateLabel("Forma de pagamento", 20, 160, 120, 20)
Local $cmbForma = GUICtrlCreateCombo("", 140, 158, 160, 24, BitOR($CBS_DROPDOWNLIST, $WS_TABSTOP))
GUICtrlSetData($cmbForma, "Pix|Dinheiro|Cartão|Boleto|Transferência", "Pix")
GUICtrlCreateLabel("Cidade/UF", 340, 160, 120, 20)
Local $inpCidadeUF = GUICtrlCreateInput("São Paulo/SP", 430, 158, 120, 24)
GUICtrlCreateLabel("Data", 20, 200, 120, 20)
Local $dtData = GUICtrlCreateDate(StringFormat("%04d/%02d/%02d", @YEAR, @MON, @MDAY), 140, 198, 240, 24)
GUICtrlCreateLabel("Empresa", 20, 240, 120, 20)
Local $inpEmpresaNome = GUICtrlCreateInput("Minha Empresa LTDA", 140, 238, 410, 24)
GUICtrlCreateLabel("CPF/CNPJ", 20, 280, 120, 20)
Local $inpEmpresaDoc = GUICtrlCreateInput("12.345.678/0001-90", 140, 278, 180, 24)
GUICtrlCreateLabel("CEP", 340, 280, 40, 20)
Local $inpCEP = GUICtrlCreateInput("01001-000", 370, 278, 120, 24)
Local $btnCEP = GUICtrlCreateButton("Buscar CEP", 500, 278, 120, 24)
GUICtrlCreateLabel("Endereço", 20, 320, 120, 20)
Local $inpEmpresaEndereco = GUICtrlCreateInput("Rua Exemplo, 123, Centro", 140, 318, 410, 24)
Local $chkCopia = GUICtrlCreateCheckbox("Adicionar marca d'água com nome da empresa", 20, 340, 320, 24)
Local $btnGerar = GUICtrlCreateButton("Gerar Recibo", 430, 370, 120, 30)
Local $btnCancelar = GUICtrlCreateButton("Cancelar", 560, 370, 90, 30)
GUICtrlCreateTabItem("CONFIGURAÇÕES")
GUICtrlCreateLabel("Empresa", 20, 50, 120, 20)
Local $cfgInNome = GUICtrlCreateInput("", 140, 48, 450, 24)
GUICtrlCreateLabel("CPF/CNPJ", 20, 90, 120, 20)
Local $cfgInDoc = GUICtrlCreateInput("", 140, 88, 180, 24)
Local $cfgBtnCNPJ = GUICtrlCreateButton("Buscar CNPJ", 330, 88, 100, 24)
GUICtrlCreateLabel("CEP", 20, 130, 40, 20)
Local $cfgInCEP = GUICtrlCreateInput("", 140, 128, 120, 24)
Local $cfgBtnCEP = GUICtrlCreateButton("Buscar CEP", 270, 128, 100, 24)
GUICtrlCreateLabel("Cidade/UF", 380, 130, 120, 20)
Local $cfgInCidade = GUICtrlCreateInput("", 470, 128, 120, 24)
GUICtrlCreateLabel("Endereço", 20, 170, 120, 20)
Local $cfgInEnd = GUICtrlCreateInput("", 140, 168, 450, 24)
GUICtrlCreateLabel("Logo", 20, 210, 120, 20)
Local $cfgInLogo = GUICtrlCreateInput("", 140, 208, 360, 24)
Local $cfgBtnLogo = GUICtrlCreateButton("...", 510, 208, 30, 24)
GUICtrlCreateLabel("Pasta Recibos", 20, 250, 120, 20)
Local $cfgInRecDir = GUICtrlCreateInput("", 140, 248, 360, 24)
Local $cfgBtnRec = GUICtrlCreateButton("...", 510, 248, 30, 24)
Local $cfgChkWM = GUICtrlCreateCheckbox("Marca d'água padrão", 140, 284, 200, 24)
Local $cfgChkManual = GUICtrlCreateCheckbox("Permitir alterar número manualmente", 350, 284, 250, 24)
Local $cfgBtnSalvar = GUICtrlCreateButton("Salvar", 440, 310, 80, 28)
GUICtrlCreateTabItem("EMITIDOS")
GUICtrlCreateGroup("Recibos Gerados", 20, 40, $w - 40, $h - 120)
Local $lvID = GUICtrlCreateListView("Nome|Data|Tamanho", 30, 60, $w - 60, $h - 160)
$gLV = GUICtrlGetHandle($lvID)
GUIRegisterMsg($WM_NOTIFY, "WM_NOTIFY")
Local $btnLvAtualizar = GUICtrlCreateButton("Atualizar", $w - 220, $h - 90, 90, 28)
Local $btnLvAbrir = GUICtrlCreateButton("Abrir", $w - 120, $h - 90, 90, 28)
GUICtrlCreateTabItem("SOBRE")
Local $btnChkUpd = GUICtrlCreateButton("Verificar atualizações", 20, 40, 180, 28)
Local $oSobre = ObjCreate("Shell.Explorer.2")
Local $wbSobre = GUICtrlCreateObj($oSobre, 20, 76, $w - 40, $h - 116)
GUICtrlCreateTabItem("")
GUISetState(@SW_SHOW)
Local $autoNumero = _NextNumero()
If $autoNumero <> "" Then GUICtrlSetData($inpNumero, $autoNumero)
Local $go = False
Local $cfg0 = _LoadConfig()
If $cfg0[0] <> "" Then
    GUICtrlSetData($inpEmpresaNome, $cfg0[0])
    GUICtrlSetData($cfgInNome, $cfg0[0])
EndIf
If $cfg0[1] <> "" Then
    GUICtrlSetData($inpEmpresaDoc, $cfg0[1])
    GUICtrlSetData($cfgInDoc, $cfg0[1])
EndIf
If $cfg0[2] <> "" Then
    GUICtrlSetData($inpEmpresaEndereco, $cfg0[2])
    GUICtrlSetData($cfgInEnd, $cfg0[2])
EndIf
If $cfg0[3] <> "" Then
    GUICtrlSetData($inpCidadeUF, $cfg0[3])
    GUICtrlSetData($cfgInCidade, $cfg0[3])
EndIf
GUICtrlSetData($cfgInLogo, $cfg0[5])
GUICtrlSetData($cfgInRecDir, $cfg0[4])
If $cfg0[6] = 1 Then GUICtrlSetState($chkCopia, $GUI_CHECKED)
If $cfg0[6] = 1 Then GUICtrlSetState($cfgChkWM, $GUI_CHECKED)
If $cfg0[7] = 1 Then
    GUICtrlSetState($inpNumero, $GUI_ENABLE)
    GUICtrlSetState($inpNumero, $GUI_FOCUS)
    GUICtrlSetState($cfgChkManual, $GUI_CHECKED)
Else
    GUICtrlSetState($inpNumero, $GUI_DISABLE)
    GUICtrlSetState($inpValor, $GUI_FOCUS)
EndIf
_SetAboutHtml($oSobre)
GUICtrlSetState($inpEmpresaNome, $GUI_DISABLE)
GUICtrlSetState($inpEmpresaDoc, $GUI_DISABLE)
GUICtrlSetState($inpCEP, $GUI_DISABLE)
GUICtrlSetState($btnCEP, $GUI_DISABLE)
GUICtrlSetState($inpEmpresaEndereco, $GUI_DISABLE)
GUICtrlSetState($inpCidadeUF, $GUI_DISABLE)
While 1
    Local $msg = GUIGetMsg()
    If $msg = $GUI_EVENT_CLOSE Or $msg = $btnCancelar Then
        Exit
    ElseIf $msg = $cfgBtnCNPJ Then
        Local $docX = GUICtrlRead($cfgInDoc)
        Local $nomeX = _FetchCNPJNome($docX)
        If @error Or $nomeX = "" Then
            MsgBox(16, "CNPJ", "Não foi possível obter o nome da empresa. Verifique o CNPJ.")
        Else
            GUICtrlSetData($cfgInNome, $nomeX)
        EndIf
    ElseIf $msg = $cfgBtnCEP Then
        Local $cepVal2 = GUICtrlRead($cfgInCEP)
        Local $r2 = _ViaCEPFetch($cepVal2)
        If @error Then
            MsgBox(16, "CEP", "Não foi possível obter o endereço. Verifique o CEP.")
        Else
            Local $addr2 = $r2[0]
            Local $cityUF2 = $r2[1]
            If $addr2 <> "" Then GUICtrlSetData($cfgInEnd, $addr2)
            If $cityUF2 <> "/" Then GUICtrlSetData($cfgInCidade, $cityUF2)
        EndIf
    ElseIf $msg = $cfgBtnLogo Then
        Local $p2 = FileOpenDialog("Logo", @ScriptDir, "Imagens (*.png;*.jpg;*.jpeg;*.gif)|Todos (*.*)", 1)
        If @error = 0 And $p2 <> "" Then GUICtrlSetData($cfgInLogo, $p2)
    ElseIf $msg = $cfgBtnRec Then
        Local $d2 = FileSelectFolder("Pasta para salvar recibos", "", 1, GUICtrlRead($cfgInRecDir))
        If @error = 0 And $d2 <> "" Then GUICtrlSetData($cfgInRecDir, $d2)
    ElseIf $msg = $cfgBtnSalvar Then
        Local $nomeS = GUICtrlRead($cfgInNome)
        Local $docS = GUICtrlRead($cfgInDoc)
        Local $cidS = GUICtrlRead($cfgInCidade)
        Local $endS = GUICtrlRead($cfgInEnd)
        Local $logoS = GUICtrlRead($cfgInLogo)
        Local $dirS = GUICtrlRead($cfgInRecDir)
        If $dirS = "" Then $dirS = @ScriptDir & "\recibos gerados"
        _EnsureDir($dirS)
        Local $wmS = 0
        If BitAND(GUICtrlRead($cfgChkWM), $GUI_CHECKED) Then $wmS = 1
        Local $manS = 0
        If BitAND(GUICtrlRead($cfgChkManual), $GUI_CHECKED) Then $manS = 1
        _SaveConfig($nomeS, $docS, $endS, $cidS, $dirS, $logoS, $wmS, $manS)
        GUICtrlSetData($inpEmpresaNome, $nomeS)
        GUICtrlSetData($inpEmpresaDoc, $docS)
        GUICtrlSetData($inpEmpresaEndereco, $endS)
        GUICtrlSetData($inpCidadeUF, $cidS)
        If $wmS = 1 Then GUICtrlSetState($chkCopia, $GUI_CHECKED) Else GUICtrlSetState($chkCopia, $GUI_UNCHECKED)
        If $manS = 1 Then GUICtrlSetState($inpNumero, $GUI_ENABLE) Else GUICtrlSetState($inpNumero, $GUI_DISABLE)
        MsgBox(64, "Configurações", "Configurações salvas.")
    ElseIf $msg = $btnChkUpd Then
        _CheckForUpdates()
    ElseIf $msg = $btnLvAtualizar Or $msg = $tabMain Then
        ; Atualiza lista quando clicar em Atualizar ou quando mudar de aba
        If GUICtrlRead($tabMain) = 2 Then
            _PopulateReceiptsList($gLV)
        EndIf
    ElseIf $msg = $btnLvAbrir Then
        Local $idx3 = _GUICtrlListView_GetSelectionMark($gLV)
        If $idx3 = -1 Then $idx3 = _GUICtrlListView_GetNextItem($gLV, -1, 0x0002)
        If $idx3 <> -1 Then
            Local $cfgR = _LoadConfig()
            $gReceiptsDir = $cfgR[4]
            If $gReceiptsDir = "" Then $gReceiptsDir = @ScriptDir & "\recibos gerados"
            Local $name3 = _GUICtrlListView_GetItemText($gLV, $idx3)
            If $name3 <> "" Then ShellExecute($gReceiptsDir & "\" & $name3)
        EndIf
    ElseIf $msg = $btnCEP Then
        Local $cepVal = GUICtrlRead($inpCEP)
        Local $r = _ViaCEPFetch($cepVal)
        If @error Then
            MsgBox(16, "CEP", "Não foi possível obter o endereço. Verifique o CEP.")
        Else
            Local $addr = $r[0]
            Local $cityUF = $r[1]
            If $addr <> "" Then GUICtrlSetData($inpEmpresaEndereco, $addr)
            If $cityUF <> "/" Then GUICtrlSetData($inpCidadeUF, $cityUF)
        EndIf
    ElseIf $msg = $btnGerar Then
        Local $numero = GUICtrlRead($inpNumero)
        Local $valorStr = GUICtrlRead($inpValor)
        $valorStr = StringReplace($valorStr, " ", "")
        $valorStr = StringReplace($valorStr, ".", "")
        $valorStr = StringReplace($valorStr, ",", ".")
        Local $valor = Number($valorStr)
        Local $cliente = GUICtrlRead($inpCliente)
        Local $descricao = GUICtrlRead($inpDescricao)
        Local $forma_pagamento = GUICtrlRead($cmbForma)
        Local $dval = GUICtrlRead($dtData)
        Local $dia = @MDAY
        Local $mes_nome = $meses[Int(@MON) - 1]
        Local $ano = @YEAR
        Local $sdate = StringLeft(StringReplace($dval, "-", "/"), 10)
        Local $parts = StringSplit($sdate, "/", 2)
        If UBound($parts) >= 3 Then
            $ano = Number($parts[0])
            Local $mnum = Number($parts[1])
            $dia = Number($parts[2])
            If $mnum >= 1 And $mnum <= 12 Then $mes_nome = $meses[$mnum - 1]
        EndIf
        Local $cfgXTmp = _LoadConfig()
        Local $empresa_endereco = $cfgXTmp[2]
        Local $empresa_doc = $cfgXTmp[1]
        Local $empresa_nome = $cfgXTmp[0]
        Local $marca = BitAND(GUICtrlRead($chkCopia), $GUI_CHECKED) <> 0
        _GerarRecibo($numero, $valor, $cliente, $descricao, $forma_pagamento, $dia, $mes_nome, $ano, $empresa_endereco, $empresa_doc, $empresa_nome, $marca)
        GUICtrlSetData($inpNumero, _NextNumero())
        GUICtrlSetData($inpValor, "")
        GUICtrlSetData($inpCliente, "")
        GUICtrlSetData($inpDescricao, "")
        GUICtrlSetData($cmbForma, "Pix|Dinheiro|Cartão|Boleto|Transferência", "Pix")
        GUICtrlSetData($dtData, StringFormat("%04d/%02d/%02d", @YEAR, @MON, @MDAY))
        GUICtrlSetState($inpNumero, $GUI_FOCUS)
    EndIf
WEnd

Func _MesNomeToNum($nome)
    Local $mesesN[12] = ["janeiro","fevereiro","março","abril","maio","junho","julho","agosto","setembro","outubro","novembro","dezembro"]
    For $i = 0 To 11
        If StringLower($nome) = $mesesN[$i] Then Return $i + 1
    Next
    Return @MON
EndFunc

Func _GerarRecibo($numero, $valor, $cliente, $descricao, $forma_pagamento, $dia, $mes_nome, $ano, $empresa_endereco, $empresa_doc, $empresa_nome, $marcaDagua)
    Local $cfgX = _LoadConfig()
    Global $gReceiptsDir
    $gReceiptsDir = $cfgX[4]
    If $gReceiptsDir = "" Then $gReceiptsDir = @ScriptDir & "\recibos gerados"
    _EnsureDir($gReceiptsDir)
    Local $logoPath = $cfgX[5]
    If $logoPath = "" Or FileExists($logoPath) = 0 Then
        $logoPath = @ScriptDir & "\logo.png"
        If FileExists($logoPath) = 0 Then $logoPath = @ScriptDir & "\configurações\logo.png"
    EndIf
    Local $logoHtml = _ImgTagFromPath($logoPath, 36)
    Local $watermarkHtml = ""
    If $marcaDagua Then
        Local $wmText = _HtmlEncode($empresa_nome)
        $watermarkHtml = '<div style="position:fixed;top:35%;left:10%;opacity:.06;font-size:100px;transform:rotate(-20deg);user-select:none;">' & $wmText & '</div>'
    EndIf
    Local $data = ObjCreate("Scripting.Dictionary")
    $data.Add("numero", $numero)
    $data.Add("valor", StringFormat("%.2f", $valor))
    $data.Add("cliente", $cliente)
    $data.Add("valor_extenso", _NumeroPorExtensoBRL($valor))
    $data.Add("descricao", $descricao)
    $data.Add("forma_pagamento", $forma_pagamento)
    $data.Add("cidade_uf", $cfgX[3])
    $data.Add("dia", $dia)
    $data.Add("mes_nome", $mes_nome)
    $data.Add("ano", $ano)
    $data.Add("empresa_endereco", $empresa_endereco)
    $data.Add("empresa_doc", $empresa_doc)
    $data.Add("empresa_nome", $empresa_nome)
    $data.Add("logo", $logoHtml)
    $data.Add("watermark", $watermarkHtml)
    Local $rawKeys[2] = ["logo","watermark"]
    Global $tpl
    Local $html = _FillTemplate($tpl, $data, $rawKeys)
    Local $outPath = @TempDir & "\recibo_" & @YEAR & @MON & @MDAY & "_" & @HOUR & @MIN & @SEC & ".html"
    Local $fh = FileOpen($outPath, 2 + 128)
    If $fh = -1 Then
        MsgBox(16, "Saída", "Não foi possível criar o HTML temporário em " & @TempDir)
        Return SetError(1, 0, "")
    EndIf
    FileWrite($fh, $html)
    FileClose($fh)
    Local $numeroFile = _SafeFileName($numero)
    If $numeroFile = "" Then $numeroFile = @YEAR & @MON & @MDAY & "_" & @HOUR & @MIN & @SEC
    Local $clienteFile = _SafeFileName($cliente)
    If $clienteFile = "" Then $clienteFile = "cliente"
    Local $mesNum = _MesNomeToNum($mes_nome)
    Local $diaNum = Number($dia)
    Local $dateStr = StringFormat("%04d-%02d-%02d", Number($ano), Number($mesNum), $diaNum)
    Local $pdfPath = $gReceiptsDir & "\recibo_" & $numeroFile & "_" & $clienteFile & "_" & $dateStr & ".pdf"
    $pdfPath = _UniquePath($pdfPath)
    Local $browser = _FindChromium()
    If $browser <> "" Then
        Local $cmd = '"' & $browser & '" --headless=new --disable-gpu --allow-file-access-from-files --print-to-pdf="' & $pdfPath & '" --print-to-pdf-no-header "' & _ToFileUrl($outPath) & '"'
        RunWait($cmd, @ScriptDir, @SW_HIDE)
        If FileExists($pdfPath) Then
            FileDelete($outPath)
            _SaveLastNumero($numero)
            ShellExecute($pdfPath)
            Return $pdfPath
        Else
            ShellExecute($outPath)
            Return SetError(2, 0, "")
        EndIf
    Else
        ShellExecute($outPath)
        Return SetError(3, 0, "")
    EndIf
EndFunc
