// v1.4.7 — balances are saved per run, not global mutable settings.
// "legacy" preserves the exact v1.4.7 parameters for upgraded saves.
export const DIFFICULTY_PRESETS = Object.freeze({
  rookie: Object.freeze({name:'新手',incomeFactor:1.12,jobFactor:1.25,positiveNewsChance:.44,weeklyMin:.02,weeklyMax:.045,referralChance:.09,performanceOffset:-7,performanceCap:81}),
  normal: Object.freeze({name:'普通',incomeFactor:.86,jobFactor:.94,positiveNewsChance:.32,weeklyMin:.035,weeklyMax:.07,referralChance:.065,performanceOffset:0,performanceCap:88}),
  elite: Object.freeze({name:'精英',incomeFactor:.57,jobFactor:.55,positiveNewsChance:.17,weeklyMin:.07,weeklyMax:.12,referralChance:.04,performanceOffset:4,performanceCap:92}),
  legacy: Object.freeze({name:'旧版兼容',incomeFactor:.65,jobFactor:.65,positiveNewsChance:.25,weeklyMin:.05,weeklyMax:.10,referralChance:.05,performanceOffset:0,performanceCap:88})
});
export const DIFFICULTY=DIFFICULTY_PRESETS.legacy; // old, tested default
export const getDifficulty=(key)=>DIFFICULTY_PRESETS[key]||DIFFICULTY_PRESETS.legacy;
export const SAVE_KEY = 'balance-survival-v1-2-3';
export const MUSIC_SAVE_KEY = 'balance-music-v1-3';
