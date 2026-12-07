import "./globals.css";
export const metadata = { title: "Executive Surfing", description: "Aulas de surf em pequenos grupos" };
export const viewport = { width: "device-width", initialScale: 1, viewportFit: "cover" as const };
export default function Layout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="pt-PT"><body>
      <h1>Executive <span>Surfing</span></h1>
      <p className="sub">Pequenos grupos (máx. 8) · Sem crowd · Mais performance</p>
      {children}
    </body></html>
  );
}
