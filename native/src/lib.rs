use std::ffi::{c_char, CStr};
use std::os::raw::c_int;

#[repr(C)]
#[derive(Clone, Copy)]
pub struct JsonToken {
    pub type_: c_int,
    pub start: i64,
    pub end: i64,
    pub parent: i64,
}

const TOK_OBJ_START: c_int = 0;
const TOK_OBJ_END: c_int = 1;
const TOK_ARR_START: c_int = 2;
const TOK_ARR_END: c_int = 3;
const TOK_STRING: c_int = 4;
const TOK_NUMBER: c_int = 5;
const TOK_BOOL: c_int = 6;
const TOK_NULL: c_int = 7;
const TOK_KEY: c_int = 8;

const ERR_INVALID: c_int = -1;
const ERR_BUF_SMALL: c_int = -2;
const ERR_UNEXPECTED: c_int = -3;
const ERR_UNTERM_STR: c_int = -4;

fn is_ws(b: u8) -> bool {
    b == b' ' || b == b'\t' || b == b'\n' || b == b'\r'
}

fn skip_ws(s: &[u8], mut i: usize) -> usize {
    while i < s.len() && is_ws(s[i]) {
        i += 1;
    }
    i
}

fn parse_str(s: &[u8], start: usize) -> Result<usize, c_int> {
    let mut i = start + 1;
    while i < s.len() {
        if s[i] == b'\\' {
            i += 2;
            if i > s.len() {
                return Err(ERR_UNTERM_STR);
            }
        } else if s[i] == b'"' {
            return Ok(i + 1);
        } else {
            i += 1;
        }
    }
    Err(ERR_UNTERM_STR)
}

fn parse_num(s: &[u8], start: usize) -> usize {
    let mut i = start;
    if s[i] == b'-' {
        i += 1;
    }
    while i < s.len() && s[i].is_ascii_digit() {
        i += 1;
    }
    if i < s.len() && s[i] == b'.' {
        i += 1;
        while i < s.len() && s[i].is_ascii_digit() {
            i += 1;
        }
    }
    if i < s.len() && (s[i] == b'e' || s[i] == b'E') {
        i += 1;
        if i < s.len() && (s[i] == b'+' || s[i] == b'-') {
            i += 1;
        }
        while i < s.len() && s[i].is_ascii_digit() {
            i += 1;
        }
    }
    i
}

fn lookahead_colon(s: &[u8], end: usize) -> bool {
    let mut j = end;
    while j < s.len() && is_ws(s[j]) {
        j += 1;
    }
    j < s.len() && s[j] == b':'
}

#[no_mangle]
pub unsafe extern "C" fn json_tokenize(
    json: *const c_char,
    tokens: *mut JsonToken,
    max_tokens: c_int,
) -> c_int {
    if json.is_null() || tokens.is_null() || max_tokens <= 0 {
        return ERR_INVALID;
    }

    let c_str = CStr::from_ptr(json);
    let s = c_str.to_bytes();
    let len = s.len();
    let max = max_tokens as usize;
    let mut count: usize = 0;
    let mut i: usize = 0;
    let mut stk: Vec<usize> = Vec::with_capacity(64);

    while i < len {
        i = skip_ws(s, i);
        if i >= len {
            break;
        }

        let c = s[i];

        if c == b'{' || c == b'}' || c == b'[' || c == b']' {
            if count >= max {
                return ERR_BUF_SMALL;
            }
            let is_open = c == b'{' || c == b'[';
            let tok_type = match c {
                b'{' => TOK_OBJ_START,
                b'}' => TOK_OBJ_END,
                b'[' => TOK_ARR_START,
                _ => TOK_ARR_END,
            };
            // For open brackets: parent is current stack top (outer container)
            // For close brackets: parent is stack top AFTER popping (matching open's parent)
            let parent = if is_open {
                stk.last().copied().map(|p| p as i64).unwrap_or(-1)
            } else {
                stk.pop();
                stk.last().copied().map(|p| p as i64).unwrap_or(-1)
            };
            if is_open {
                stk.push(count);
            }
            tokens.add(count).write(JsonToken {
                type_: tok_type,
                start: i as i64,
                end: (i + 1) as i64,
                parent,
            });
            count += 1;
            i += 1;
        } else if c == b'"' {
            match parse_str(s, i) {
                Ok(end) => {
                    if count >= max {
                        return ERR_BUF_SMALL;
                    }
                    let parent = stk.last().copied().map(|p| p as i64).unwrap_or(-1);
                    tokens.add(count).write(JsonToken {
                        type_: if lookahead_colon(s, end) { TOK_KEY } else { TOK_STRING },
                        start: i as i64,
                        end: end as i64,
                        parent,
                    });
                    count += 1;
                    i = end;
                }
                Err(e) => return e,
            }
        } else if c == b't' && i + 4 <= len && s[i + 1] == b'r' && s[i + 2] == b'u' && s[i + 3] == b'e' {
            if count >= max { return ERR_BUF_SMALL; }
            let parent = stk.last().copied().map(|p| p as i64).unwrap_or(-1);
            tokens.add(count).write(JsonToken { type_: TOK_BOOL, start: i as i64, end: (i + 4) as i64, parent });
            count += 1;
            i += 4;
        } else if c == b'f' && i + 5 <= len && s[i + 1] == b'a' && s[i + 2] == b'l' && s[i + 3] == b's' && s[i + 4] == b'e' {
            if count >= max { return ERR_BUF_SMALL; }
            let parent = stk.last().copied().map(|p| p as i64).unwrap_or(-1);
            tokens.add(count).write(JsonToken { type_: TOK_BOOL, start: i as i64, end: (i + 5) as i64, parent });
            count += 1;
            i += 5;
        } else if c == b'n' && i + 4 <= len && s[i + 1] == b'u' && s[i + 2] == b'l' && s[i + 3] == b'l' {
            if count >= max { return ERR_BUF_SMALL; }
            let parent = stk.last().copied().map(|p| p as i64).unwrap_or(-1);
            tokens.add(count).write(JsonToken { type_: TOK_NULL, start: i as i64, end: (i + 4) as i64, parent });
            count += 1;
            i += 4;
        } else if c == b'-' || c.is_ascii_digit() {
            let start = i;
            let end = parse_num(s, i);
            if count >= max { return ERR_BUF_SMALL; }
            let parent = stk.last().copied().map(|p| p as i64).unwrap_or(-1);
            tokens.add(count).write(JsonToken { type_: TOK_NUMBER, start: start as i64, end: end as i64, parent });
            count += 1;
            i = end;
        } else if c == b',' || c == b':' {
            i += 1;
        } else {
            return ERR_UNEXPECTED;
        }
    }

    count as c_int
}
