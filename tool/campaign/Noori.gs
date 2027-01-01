// Bound to a private Google Sheet. Enable the Google Analytics Data API service.
function nooriRows(report) {
  const records = new Map();
  if (report.metadata?.dataLossFromOtherRow || report.metadata?.subjectToThresholding ||
      Number(report.rowCount || 0) > (report.rows || []).length) {
    throw Error('Incomplete or thresholded GA4 data. Previous snapshot preserved.');
  }
  for (const row of report.rows || []) {
    const [cohort, campaign, day] = row.dimensionValues.map(v => v.value);
    const n = Number(day);
    if (![0,1,7,30].includes(n)) continue;
    const key = JSON.stringify([cohort,campaign]);
    if (!records.has(key)) records.set(key,{cohort,campaign,days:{}});
    const value = Number(row.metricValues[0].value);
    if (!Number.isSafeInteger(value) || value < 0) throw Error('Unexpected count');
    records.get(key).days[n] = value;
  }
  return Array.from(records.values()).map(({cohort,campaign,days}) => {
    const total = days[0];
    if (!total) throw Error('Missing acquisition baseline');
    const safe = /^[\s\u0000-\u001f]*[=+@-]/.test(campaign) ? "'"+campaign : campaign;
    const row = [cohort.slice(1),safe,total];
    for (const d of [1,7,30]) {
      const active = days[d];
      if (active > total) throw Error('Review cohort attribution');
      row.push(active ?? '',active == null ? '' : active / total);
    }
    return row;
  });
}

function refreshNoori() {
  const props = PropertiesService.getScriptProperties();
  const property = props.getProperty('GA4_PROPERTY_ID');
  const stream = props.getProperty('ANDROID_STREAM_ID');
  const zone = props.getProperty('GA4_TIMEZONE');
  if (!zone || ![property,stream].every(id => /^[1-9]\d*$/.test(id || ''))) {
    throw Error('Set GA4_PROPERTY_ID, ANDROID_STREAM_ID and GA4_TIMEZONE');
  }
  const today = Utilities.formatDate(new Date(),zone,'yyyy-MM-dd');
  const ago = n => new Date(Date.parse(today+'T00:00:00Z') - n*86400000).toISOString().slice(0,10);
  const rows = [['First session','First user campaign','Day 0 users','D1 active','D1 rate',
    'D7 active','D7 rate','D30 active','D30 rate']];
  // Up to four cohorts per request. Exclude today and yesterday for reporting lag.
  for (let start=2; start<=33; start+=4) {
    const cohorts = [0,1,2,3].map(i => {
      const date = ago(start+i);
      return {name:'C'+date.replace(/-/g,''),dimension:'firstSessionDate',
        dateRange:{startDate:date,endDate:date}};
    });
    const request = {
      dimensions:['cohort','firstUserCampaignName','cohortNthDay'].map(name=>({name})),
      metrics:[{name:'cohortActiveUsers'}],
      dimensionFilter:{filter:{fieldName:'streamId',stringFilter:{matchType:'EXACT',value:stream}}},
      cohortSpec:{cohorts,cohortsRange:{granularity:'DAILY',startOffset:0,endOffset:30}},
      limit:'100000'
    };
    const report = AnalyticsData.Properties.runReport(request,'properties/'+property);
    for (const row of nooriRows(report)) {
      const age = [0,1,2,3].map(i=>start+i).find(n=>ago(n).replace(/-/g,'')===row[0]);
      if (age == null) throw Error('Unexpected cohort');
      [1,7,30].forEach((d,i)=>{if(age<d+2) row[3+2*i]=row[4+2*i]='';});
      rows.push(row);
    }
  }
  if (rows.length===1) throw Error('No Android cohort data returned. Previous snapshot preserved.');
  const book = SpreadsheetApp.getActiveSpreadsheet();
  const name = 'Noori GA4 cohorts';
  const sheet = book.getSheetByName(name) || book.insertSheet(name);
  const last = sheet.getLastRow();
  if (rows.length>sheet.getMaxRows()) sheet.insertRowsAfter(sheet.getMaxRows(),rows.length-sheet.getMaxRows());
  sheet.getRange(1,1,rows.length,9).setValues(rows);
  if (last>rows.length) sheet.getRange(rows.length+1,1,last-rows.length,9).clearContent();
  sheet.setFrozenRows(1);
  for(const col of [5,7,9]) sheet.getRange(2,col,rows.length-1).setNumberFormat('0.0%');
  sheet.getRange('K1:K2').setValues([['Last successful refresh'],[new Date()]]);
  sheet.getRange('A1:I1').setBackground('#073e32').setFontColor('#ffe4a1').setFontWeight('bold');
  sheet.autoResizeColumns(1,11);
}

function enableDailyNoori() {
  refreshNoori();
  if (!ScriptApp.getProjectTriggers().some(t=>t.getHandlerFunction()==='refreshNoori')) {
    ScriptApp.newTrigger('refreshNoori').timeBased().everyDays(1).atHour(9).create();
  }
}

// One Play Console date range, one row per UTM campaign. Never sum daily
// visitor counts as unique visitors across a longer reporting period.
const playHeaders = ['Start (YYYY-MM-DD)','End (YYYY-MM-DD)','UTM campaign','Store listing visitors','Store listing acquisitions'];

function prepareNooriPlay() {
  const book = SpreadsheetApp.getActiveSpreadsheet();
  const sheet = book.getSheetByName('Play input') || book.insertSheet('Play input');
  if (sheet.getLastRow()) throw Error('Play input already exists. Existing rows preserved.');
  sheet.getRange('A:C').setNumberFormat('@');
  sheet.getRange(1,1,1,5).setValues([playHeaders]).setBackground('#073e32').setFontColor('#ffe4a1');
  sheet.setFrozenRows(1);
  sheet.autoResizeColumns(1,5);
}

function nooriPlayRows(input) {
  if (input.length < 2 || JSON.stringify(input[0]) !== JSON.stringify(playHeaders)) {
    throw Error('Check Play input headers and add campaign data.');
  }
  const seen = new Set();
  const rows = [];
  const validDate = s => typeof s==='string' && /^\d{4}-\d\d-\d\d$/.test(s) &&
    Number.isFinite(Date.parse(s)) && new Date(s).toISOString().slice(0,10)===s;
  for (const [start,end,name,visitors,acquired] of input.slice(1)) {
    if ([start,end,name,visitors,acquired].every(v=>v==='')) continue;
    if (!validDate(start) || !validDate(end) || start>end ||
        (rows.length && (rows[0][0]!==start || rows[0][1]!==end))) {
      throw Error('Use one valid reporting period for all campaigns.');
    }
    if (typeof name!=='string' || !/^[A-Za-z0-9][A-Za-z0-9_.-]{0,99}$/.test(name) || seen.has(name)) {
      throw Error('Use unique campaign codes only. Exclude totals and unknown sources.');
    }
    if (![visitors,acquired].every(n=>Number.isSafeInteger(n) && n>=0) || acquired>visitors) {
      throw Error('Check Play counts. Missing values cannot be treated as zero.');
    }
    seen.add(name);
    rows.push([start,end,name,visitors,acquired,visitors ? acquired/visitors : '']);
  }
  if (!rows.length) throw Error('No Play data.');
  return rows.sort((a,b)=>b[4]-a[4] || b[3]-a[3] || a[2].localeCompare(b[2]));
}

function refreshNooriPlay() {
  const book = SpreadsheetApp.getActiveSpreadsheet();
  const source = book.getSheetByName('Play input');
  if (!source || source.getLastRow()<2) throw Error('Run prepareNooriPlay and paste values first.');
  const range = source.getRange(1,1,source.getLastRow(),5);
  if (range.getFormulas().some(row=>row.some(Boolean))) throw Error('Paste values only.');
  const rows = nooriPlayRows(range.getValues());
  const sheet = book.getSheetByName('Noori Play campaigns') || book.insertSheet('Noori Play campaigns');
  const last = sheet.getLastRow();
  const size = rows.length+1;
  if (size>sheet.getMaxRows()) sheet.insertRowsAfter(sheet.getMaxRows(),size-sheet.getMaxRows());
  sheet.getRange('A:C').setNumberFormat('@');
  sheet.getRange(1,1,size,6).setValues([playHeaders.concat('Conversion rate'),...rows]);
  if (last>size) sheet.getRange(size+1,1,last-size,6).clearContent();
  sheet.getRange(2,6,rows.length,1).setNumberFormat('0.0%');
  sheet.getRange('A1:F1').setBackground('#073e32').setFontColor('#ffe4a1').setFontWeight('bold');
  sheet.getRange('H1:H2').setValues([['Last successful refresh'],[new Date()]]);
  sheet.setFrozenRows(1);
  sheet.autoResizeColumns(1,8);
}
