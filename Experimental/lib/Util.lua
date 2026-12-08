local Util = {}

function Util.log(s)
  reaper.ShowConsoleMsg(string.format("[%d] %s\n", os.time(), s))
end

function Util.splitHeadTail(a)
  local head, tail

  assert(#a > 0)

  head = a[1]
  tail = {}
  for i = 2, #a do
    tail[#tail + 1] = a[i]
  end
  return head, tail
end

return Util
