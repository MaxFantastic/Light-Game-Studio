import {getLastSaveResult,onSaveResult} from '../core/state.js';
import {el} from './dom.js';
import {toast} from './notifications.js';

export const SAVE_FAILURE_MESSAGE='保存失败，进度尚未写入。请保持窗口开启，检查浏览器存储后重试。';

export function initSaveFeedback(){
  let failed=false;
  const update=result=>{
    if(!result)return;
    if(!result.ok){
      el('pauseSaveMessage').textContent=SAVE_FAILURE_MESSAGE;
      if(!failed)toast(SAVE_FAILURE_MESSAGE,'bad');
      failed=true;
    }else if(failed){
      failed=false;
      el('pauseSaveMessage').textContent='存档已恢复保存。';
      toast('存档已恢复保存','good');
    }
  };
  const unsubscribe=onSaveResult(update);
  update(getLastSaveResult());
  return unsubscribe;
}
