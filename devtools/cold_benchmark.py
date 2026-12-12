"""Synthetic cold-store experiment. Development only, never opens a pet profile."""
from pathlib import Path
import sqlite3,time,tempfile,statistics,psutil,json
def ms():return time.perf_counter()*1000
def run(n):
 with tempfile.TemporaryDirectory() as tmp:
  path=Path(tmp)/'events.db'
  def connect():
   db=sqlite3.connect(path)
   db.execute('pragma cache_size=-2048')
   db.execute('pragma temp_store=file')
   return db
  db=connect()
  db.execute('create table events(id integer primary key,day int,body text)')
  topics='接球 阅读 桂花茶 喂食 散步 运动 换装 静坐 洗漱 休息'.split()
  t=ms()
  db.executemany('insert into events values(?,?,?)',((i,i//100,'一起'+topics[i%10]+' 纪念'+str(i)) for i in range(n)))
  db.commit();write=ms()-t;size=path.stat().st_size
  db.execute('create index days on events(day,id)')
  db.execute("create virtual table search using fts5(terms,content='')")
  t=ms()
  db.executemany('insert into search(rowid,terms) values(?,?)',((i,topics[i%10]+' 纪念 '+str(i)) for i in range(n)))
  db.commit();idx=ms()-t;db.close()
  t=ms();db=connect();db.execute('select count(*) from events where day=0').fetchone();start=ms()-t
  lat=[];hit=0
  for k in range(100):
   i=(k*7919+13)%n
   t=ms();r=db.execute("select rowid from search where terms match ? limit 3",('纪念 '+str(i),)).fetchall();lat.append(ms()-t);hit+=int((i,) in r)
  t=ms();summary=db.execute('select substr(body,1,4),count(*) from events where day=? group by 1',(n//100-1,)).fetchall();summ=ms()-t
  t=ms();db.execute('create temp table merged as select day,substr(body,1,4),count(*) from events where day>=? group by 1,2',(n//100-10,));merge=ms()-t
  t=ms()
  for i in range(100):
   db.execute("insert into search(search,rowid,terms) values('delete',?,?)",(i,topics[i%10]+' 纪念 '+str(i)))
  db.execute('delete from events where day=0');db.commit();deletion=ms()-t
  assert not db.execute("select rowid from search where search match '纪念 13'").fetchall()
  print(json.dumps(dict(n=n,data=size,index=path.stat().st_size-size,write_ms=write,index_ms=idx,open_ms=start,rss=psutil.Process().memory_info().rss,p50_ms=statistics.median(lat),p95_ms=sorted(lat)[94],summary_ms=summ,merge1000_ms=merge,delete100_ms=deletion,hits=hit)),flush=True)
  db.close()
for n in (1000,10000,100000,1000000):run(n)
