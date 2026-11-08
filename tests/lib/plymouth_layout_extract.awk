# Extract only Atlas's pure vertical layout arithmetic for coordinate tests.
# This is not a Plymouth interpreter or a rendering/callback simulator.
BEGIN {
    split("if H asset_h oy prompt_y bullet_y msg_y lower_height Window.GetHeight global.entry_line_height global.prompt_height global.bullet_height global.msg_height global.prompt_sprite global.bullet_sprite global.msg_sprite global.prompt_sprite.SetY global.bullet_sprite.SetY global.msg_sprite.SetY", names, " ")
    for (name in names) allowed[names[name]]=1
}
function fail(message) { print "layout source: " message > "/dev/stderr"; bad=1; exit 1 }
function compact(s) { gsub(/[[:space:]]/, "", s); return s }
function require(body, text, message) { if (!index(compact(body), text)) fail(message) }
function before(body, first, second, message, a, b) {
    body=compact(body); a=index(body, first); b=index(body, second)
    if (!a || !b || a >= b) fail(message)
}
function arithmetic(line, statement, expression, tokens, token) {
    statement=line
    sub(/^[[:space:]]*/, "", statement)
    if (statement ~ /^if[[:space:]]*\(/)
        sub(/^if[[:space:]]*\([^()]*\)[[:space:]]*/, "", statement)
    if (statement !~ /^(asset_h|oy|prompt_y|bullet_y|msg_y|lower_height)[[:space:]]*=/ &&
        statement !~ /^global\.(prompt|bullet|msg)_sprite\.SetY\((prompt_y|bullet_y|msg_y)\);$/)
        fail("unsupported layout statement")
    tokens=line
    while (match(tokens, /[A-Za-z_][A-Za-z0-9_.]*/)) {
        token=substr(tokens, RSTART, RLENGTH)
        if (!(token in allowed))
            fail("unsupported layout identifier: " token)
        tokens=substr(tokens, 1, RSTART-1) substr(tokens, RSTART+RLENGTH)
    }
    gsub(/[[:space:]0-9()+*\/;<>=.-]/, "", tokens)
    if (tokens != "") fail("unsupported layout punctuation")
    expression=line
    gsub(/[^;]/, "", expression)
    if (length(expression) != 1) fail("layout statement must have one terminator")
    gsub(/Window\.GetHeight\(\)/, "frame_height", line)
    gsub(/global\.prompt_sprite\.SetY/, "record_prompt", line)
    gsub(/global\.bullet_sprite\.SetY/, "record_bullet", line)
    gsub(/global\.msg_sprite\.SetY/, "record_message", line)
    gsub(/global\./, "", line)
    return line
}
{
    line=$0
    sub(/#.*/, "", line)
    if (line ~ /^[[:space:]]*$/) next
    if (line ~ /^fun[[:space:]]+[A-Za-z_][A-Za-z0-9_]*\(/) {
        if (function_name != "") fail("nested function")
        function_name=line
        sub(/^fun[[:space:]]+/, "", function_name)
        sub(/\(.*/, "", function_name)
        if (++seen_function[function_name] != 1) fail("duplicate function")
        depth=1
        next
    }
    if (function_name != "") {
        braces=line; opened=gsub(/\{/, "", braces)
        braces=line; closed=gsub(/\}/, "", braces)
        if (function_name == "layout_entry") {
            if (line !~ /^[[:space:]]*}[[:space:]]*$/) {
                if (opened || closed) fail("layout must use flat statements")
                layout[++layout_count]=arithmetic(line)
                if (line ~ /global\.prompt_sprite\.SetY\(prompt_y\)/) prompt_sink++
                if (line ~ /global\.bullet_sprite\.SetY\(bullet_y\)/) bullet_sink++
                if (line ~ /global\.msg_sprite\.SetY\(msg_y\)/) message_sink++
            }
        } else {
            bodies[function_name]=bodies[function_name] line "\n"
            if (compact(line) == "layout_entry();" && depth == 1) layout_call[function_name]++
        }
        depth+=opened-closed
        if (depth < 0) fail("unbalanced function")
        if (depth == 0) function_name=""
        next
    }
    top=top line "\n"
    if (line ~ /^(asset_h|oy|prompt_y|bullet_y|msg_y)[[:space:]]*=/) {
        name=line; sub(/[[:space:]]*=.*/, "", name)
        if (++seen_old[name] != 1) fail("duplicate legacy coordinate")
        old[++old_count]=arithmetic(line)
    }
}
END {
    if (bad) exit 1
    if (function_name != "") fail("unterminated function")
    require(top, "H=Window.GetHeight();", "framebuffer height binding missing")
    require(top, "Plymouth.SetDisplayPasswordFunction(display_password_callback);", "password callback missing")
    require(top, "Plymouth.SetDisplayNormalFunction(display_normal_callback);", "normal callback missing")
    require(top, "Plymouth.SetMessageFunction(display_message_callback);", "message callback missing")
    require(top, "Plymouth.SetHideMessageFunction(hide_message_callback);", "hide callback missing")
    p=bodies["display_password_callback"]; m=bodies["display_message_callback"]
    n=bodies["display_normal_callback"]; h=bodies["hide_message_callback"]
    require(p, "pimg=Image.Text(prompt_text,", "prompt image wiring missing")
    require(p, "global.prompt_sprite=Sprite(pimg);", "prompt sprite wiring missing")
    require(p, "bimg=Image.Text(dots,", "bullet image wiring missing")
    require(p, "global.bullet_sprite=Sprite(bimg);", "bullet sprite wiring missing")
    require(p, "for(i=0;i<bullets;i++)dots=dots+\"•\";", "masking loop missing")
    require(p, "if(bullets>0)", "bullet visibility guard missing")
    require(p, "global.bullet_sprite=NULL;", "empty bullet clearing missing")
    require(n, "global.prompt_sprite=NULL;", "normal prompt clearing missing")
    require(n, "global.bullet_sprite=NULL;", "normal bullet clearing missing")
    require(m, "mimg=Image.Text(text,", "message image wiring missing")
    require(m, "global.msg_sprite=Sprite(mimg);", "message sprite wiring missing")
    require(h, "global.msg_sprite=NULL;", "message clearing missing")
    if (p m n h ~ /(^|[^A-Za-z_])(return|break|continue)[[:space:];]/) fail("unsupported callback control flow")
    if (layout_count) {
        require(top, "prompt_height=0;", "initial prompt height missing")
        require(top, "bullet_height=0;", "initial bullet height missing")
        require(top, "msg_height=0;", "initial message height missing")
        require(top, "entry_line_image=Image.Text(\"•\",", "empty entry image missing")
        require(top, "entry_line_height=entry_line_image.GetHeight();", "empty entry height missing")
        require(p, "global.prompt_height=pimg.GetHeight();", "password height wiring missing")
        require(p, "global.bullet_height=bimg.GetHeight();", "bullet height wiring missing")
        require(p, "global.bullet_height=0;", "empty bullet height clearing missing")
        require(n, "global.prompt_height=0;", "normal prompt height clearing missing")
        require(n, "global.bullet_height=0;", "normal bullet height clearing missing")
        require(m, "global.msg_height=mimg.GetHeight();", "message height wiring missing")
        require(h, "global.msg_height=0;", "message height clearing missing")
        before(p, "pimg=Image.Text(", "global.prompt_height=pimg.GetHeight();", "prompt measured before image creation")
        before(p, "bimg=Image.Text(", "global.bullet_height=bimg.GetHeight();", "bullet measured before image creation")
        before(m, "mimg=Image.Text(", "global.msg_height=mimg.GetHeight();", "message measured before image creation")
        before(p, "global.prompt_height=pimg.GetHeight();", "layout_entry();", "prompt measured after layout")
        before(p, "global.bullet_height=bimg.GetHeight();", "layout_entry();", "bullet measured after layout")
        before(p, "global.bullet_height=0;", "layout_entry();", "empty bullet cleared after layout")
        before(m, "global.msg_height=mimg.GetHeight();", "layout_entry();", "message measured after layout")
        before(h, "global.msg_height=0;", "layout_entry();", "message cleared after layout")
        if (layout_call["display_password_callback"] != 1 || layout_call["display_message_callback"] != 1 || layout_call["hide_message_callback"] != 1)
            fail("callback layout wiring missing")
        if (p m n h ~ /\.SetY\(/) fail("callback bypasses shared layout")
        if (prompt_sink != 1) fail("missing prompt SetY sink")
        if (bullet_sink != 1 || message_sink != 1) fail("missing lower-row SetY sink")
        print "function layout_entry() {"
        for (i=1; i<=layout_count; i++) print layout[i]
    } else {
        if (old_count != 5) fail("legacy coordinate arithmetic missing")
        require(p, "global.prompt_sprite.SetY(global.prompt_y);", "missing prompt SetY sink")
        require(p, "global.bullet_sprite.SetY(global.bullet_y);", "missing bullet SetY sink")
        require(m, "global.msg_sprite.SetY(global.msg_y);", "missing message SetY sink")
        print "function layout_entry() { H=frame_height;"
        for (i=1; i<=old_count; i++) print old[i]
        print "if (prompt_sprite) record_prompt(prompt_y);"
        print "if (bullet_sprite) record_bullet(bullet_y);"
        print "if (msg_sprite) record_message(msg_y);"
    }
    print "}"
}
