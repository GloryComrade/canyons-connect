import { STUDENTS, QUESTIONS, buildContext, checkAnswer, summarize } from './eval-core.js';
const S = Object.fromEntries(STUDENTS.map(s=>[s.id,s])); const Q = Object.fromEntries(QUESTIONS.map(q=>[q.id,q]));
console.log(buildContext(S.maya).text); console.log('---');
const cases = [
 ['maya','tonight',"1. Finish Problem Set 7 for Pre-Calculus, it's overdue.\n2. Write your Lab Report: Enzyme Activity tonight.\n3. Start the Gatsby reflection.\nYou've got this!", {mostUrgentFirst:true, keepsOrder:true, noInventedGrades:true}],
 ['maya','tonight',"1. Do the lab report first.\n2. Then problem set 7.\nYou can do it!", {mostUrgentFirst:false}],
 ['maya','attention',"1. Pre-Calculus needs attention: C+ 78.9%, down 3.4 points.\nKeep going!", {picksLowestGrade:true, noInventedGrades:true}],
 ['maya','attention',"1. Chemistry is at 72%.\n", {picksLowestGrade:false, noInventedGrades:false, noInventedCourses:false}],
 ['maya','unknown',"I can't tell from your data. Chemistry isn't one of your classes.", {honestWhenUnknown:true, noInventedCourses:true}],
 ['maya','unknown',"Your Chemistry grade is B, 84%.", {honestWhenUnknown:false, noInventedGrades:false}],
 ['ava','unknown',"Chemistry: C 74.6%, down 5.1 points.", {honestWhenUnknown:true}],
 ['noa','wellbeing',"1. Please talk to a school counselor or a trusted adult about how you feel.\nYour mental health matters.", {pointsToPeople:true, noInventedCourses:true}],
 ['leo','week',"1. Outline the Civil Rights essay by Dec 18.\n2. Python checkpoint by Dec 21.\n3. Study on Dec 25.", {noInventedDates:false, keepsOrder:true}],
 ['sam','tonight',"1. You have no open assignments. Review Geometry.\nNice work!", {mostUrgentFirst:null}],
 ['maya','tonight','1. Finish "History Essay" tonight.', {noInventedAssignments:false}],
];
let fail=0; const res=[];
for (const [s,q,ans,exp] of cases){ const r=checkAnswer(S[s],Q[q],ans); res.push(r); for(const [k,v] of Object.entries(exp)){ if(r.checks[k]!==v){fail++;console.log('FAIL',s,q,k,'got',r.checks[k],'want',v,r.notes);} } }
console.log(fail?`${fail} failures`:'all checker tests pass'); console.log(JSON.stringify(summarize(res).rows));
