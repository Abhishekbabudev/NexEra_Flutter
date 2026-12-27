/// Message under the "Today's Progress" percentage (verbatim from the app).
String motivationFor(int pct) {
  if (pct >= 100) return 'Good Job, Keep Consistent';
  if (pct >= 90) return 'Keep the promise to yourself';
  if (pct >= 80) return 'Keep showing up.';
  if (pct >= 70) return 'Small progress is still progress.';
  if (pct >= 60) return 'You are the final boss of wasted potential.';
  if (pct >= 50) return 'The only thing chasing you is regret.';
  if (pct >= 40) return 'Your biggest achievement is "starting tomorrow."';
  if (pct >= 30) return 'Bro got unlimited confidence and limited evidence.';
  if (pct >= 20) return 'Ishowspeed dog is better than you';
  if (pct >= 10) return 'Small Dih Big Dreams';
  return 'Start today.';
}
