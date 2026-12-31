self.addEventListener('install',event=>event.waitUntil(self.skipWaiting()));
self.addEventListener('activate',event=>event.waitUntil(self.clients.claim()));
self.addEventListener('push',event=>{
 const d=event.data?.json()||{};
 const expired=d.expires<Date.now();
 event.waitUntil(self.registration.showNotification(expired?'FABERio':d.title||'FABERio',{
  body:expired?'Controlla gli aggiornamenti nell’app.':d.body,icon:'/assets/icon-192.png',tag:d.id,renotify:false
 }));
});
self.addEventListener('notificationclick',event=>{
 event.notification.close();
 event.waitUntil(self.clients.openWindow('/?avvisi=1'));
});