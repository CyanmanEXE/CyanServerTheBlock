local shared=require('scripts/logger/logger'); 
local l=shared.register('test16',{console=false}); 
l:debug_data('first',{}); local real=io.open; 
local writes=0; 
io.open=function() return {write=function() writes=writes+1; 
if writes==1 then assert(l:flush()==false); 
l:debug_data('second',{}) end; 
return true end,flush=function() return true end,close=function() return true end} end; 
assert(l:flush()); 
assert(writes==1 and #l.buffer==1); 
assert(l:flush()); 
assert(writes==2 and #l.buffer==0); 
io.open=real; 
print('Logger reentrant flush and new-entry retention passed')
