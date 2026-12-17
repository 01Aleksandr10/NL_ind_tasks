local schema = {
  volume=function(v) local n=tonumber(v);return n and n%1==0 and n>=0 and n<=100 end,
  retry_count=function(v) local n=tonumber(v);return n and n%1==0 and n>=0 and n<=10 end,
  timeout_ms=function(v) local n=tonumber(v);return n and n%1==0 and n>=100 and n<=60000 end,
  enabled=function(v) return v=="true" or v=="false" end
}
local function read_all(path)
  local f=assert(io.open(path,"rb"));local s=f:read("*a");f:close();return s
end
local function load_config(path)
  local original=read_all(path);assert(#original<=1024*1024,"Config is too large")
  local lines,index={},{}
  for raw_line in (original.."\n"):gmatch("(.-)\n") do
    local line=raw_line:gsub("\r$","");lines[#lines+1]=line
    if not line:match("^%s*[#;]") and not line:match("^%s*$") then
      local key,value=line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
      assert(key,"Malformed configuration line")
      assert(not index[key],"Duplicate key: "..key);index[key]=#lines
      assert(not schema[key] or schema[key](value),"Invalid value for "..key)
    end
  end
  if lines[#lines]=="" then table.remove(lines) end
  return lines,index
end
local function save_config(path,lines)
  local previous=read_all(path);local n=1;local backup
  repeat
    backup=path..".bak."..n;n=n+1
    local f=io.open(backup,"rb");if f then f:close() else break end
  until false
  local b=assert(io.open(backup,"wb"));assert(b:write(previous));b:close()
  local f=assert(io.open(path,"wb"));assert(f:write(table.concat(lines,"\n").."\n"));f:close()
  print("Saved; backup: "..backup)
end
local function main()
  assert(arg[1],"Usage: main.lua CONFIG [COMMANDS.txt]")
  local path=arg[1];local lines,index=load_config(path)
  local input=arg[2] and assert(io.open(arg[2],"r")) or io.stdin
  while true do
    io.write("show / set KEY VALUE / save / cancel: ")
    local command=input:read("*l");if input~=io.stdin then print(command or "<EOF>") end
    if not command or command=="cancel" or command=="quit" then print("Finished; unsaved edits discarded");break
    elseif command=="show" then for _,line in ipairs(lines) do print(line) end
    elseif command=="save" then save_config(path,lines)
    else
      local key,value=command:match("^set%s+([%w_]+)%s+(.-)%s*$")
      if not key or not schema[key] or not schema[key](value) then print("Invalid command or value; no change")
      else
        if not index[key] then lines[#lines+1]=key.."="..value;index[key]=#lines else lines[index[key]]=key.."="..value end
        print("Updated in memory: "..key)
      end
    end
  end
  if input~=io.stdin then input:close() end
end
local ok,err=pcall(main)
if not ok then io.stderr:write("ERROR: "..tostring(err).."\n");os.exit(1) end
