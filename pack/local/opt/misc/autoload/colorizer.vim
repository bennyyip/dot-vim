vim9script

var listener_ids = []

export def Disable()
  for type in keys(known_types)
    prop_type_delete(type)
  endfor
  known_types = {}

  for listener in listener_ids
    listener_remove(listener)
  endfor
  listener_ids = []
enddef

export def AttachListener()
  if &buftype != '' || &buflisted == false
    return
  endif

  if get(b:, 'colorizer_listener', 0) == 0
    b:colorizer_listener = listener_add(funcref(Listener), bufnr('%'))
    listener_ids->append(b:colorizer_listener)
  endif

  const buffer = bufnr('%')
  const save_lazy = &lazyredraw
  set lazyredraw
  UpdateRange(buffer, 1, line('$'))
  &lazyredraw = save_lazy
enddef

def Listener(buf: number, startline: number, endline: number, added: number, changes: list<any>)
  UpdateRange(buf, startline, endline + added - 1)
enddef

def UpdateRange(buf: number, line1: number, line2: number)
  for lnum in range(max([1, line1]), min([line('$'), line2]))
    ProcessSingleLine(lnum, default_extractors, buf)
  endfor
enddef


#######################
#  Private Functions  #
#######################

var known_types: dict<bool> = {}
const PREFIX = "inline_color_"
const RPREFIX = '^' .. PREFIX
const COLOR_PROP_ID = 2000

def ProcessSingleLine(lnum: number, active_extractors: list<dict<any>>, buffer: number = bufnr('%'))
  const current = getbufline(buffer, lnum)[0]
  if empty(current) | return | endif

  const to_remove = prop_list(lnum, {bufnr: buffer})->filter((_, p) => has_key(p, 'type') && p.type =~ RPREFIX)
  for p in to_remove
    silent! prop_remove({type: p.type, bufnr: buffer}, lnum)
  endfor

  const combined_pattern = GetCombinedPattern()

  var last_col = 0
  while true
    var res = matchstrpos(current, combined_pattern, last_col)
    if res[1] == -1 | break | endif

    var raw_text = res[0]
    var starts = res[1]
    var ends = res[2]
    var hex = ""

    for extractor in active_extractors
      var m = matchlist(raw_text, extractor.pattern)
      if !empty(m)
        hex = extractor.extract(m)
        break
      endif
    endfor

    if !empty(hex)
      # if hex as alpha channel, remove it for the tag
      if len(hex) > 7 && hex[0] == '#'
        hex = hex[: 6]
      endif

      const col_tag = PREFIX .. hex[1 :]

      # --- HIGHLIGHT ---
      if !has_key(known_types, col_tag)
        if prop_type_get(col_tag) == {}
          execute $"highlight {col_tag} guifg={hex} gui=bold"
          prop_type_add(col_tag, {highlight: col_tag})
        endif
        known_types[col_tag] = true
      endif

      prop_add(lnum, starts + 1, {
        type: col_tag,
        id: COLOR_PROP_ID,
        length: ends - starts,
        priority: 10,
        bufnr: buffer
      })
    endif

    last_col = ends
  endwhile
enddef

var default_extractors = [
  {
    name: 'hex',
    pattern: '\v#[0-9a-fA-F]{6}',
    extract: (m) => m[0],
    format: (r, g, b, a) => printf("#%02x%02x%02x", r, g, b),
  },
  {
    name: 'hexAlpha',
    pattern: '\v#[0-9a-fA-F]{8}',
    extract: (m) => '#' .. m[0][2 :],
    format: (r, g, b, a) => printf("0x%02x%02x%02x%02x", r, g, b, a),
  },
  {
    name: 'rgb',
    pattern: '\v\Wrgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)',
    extract: (m) => printf("#%02x%02x%02x", str2nr(m[1]), str2nr(m[2]), str2nr(m[3])),
    format: (r, g, b, a) => printf("rgb(%d, %d, %d)", r, g, b),
  },
  {
    name: 'rgba',
    pattern: '\v\Wrgba\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(,\s*[0-9.]+\s*)?\)',
    extract: (m) => printf("#%02x%02x%02x", str2nr(m[1]), str2nr(m[2]), str2nr(m[3])),
    format: (r, g, b, a) => printf("rgba(%d, %d, %d, %.1f)", r, g, b, a / 255.0),
  },
]


var combined_pattern_cache: string = null_string

export def GetCombinedPattern(): string
  if combined_pattern_cache != null_string
    return combined_pattern_cache
  endif
  var pattern = default_extractors->mapnew((_, v) => v.pattern)->join('|')
  var regex_opti = substitute(pattern, '\\\@<!(', '%(', 'g')
  combined_pattern_cache = '\v(' .. regex_opti .. ')'
  return combined_pattern_cache
enddef
