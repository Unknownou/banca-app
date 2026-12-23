import type { Metadata } from 'next';

import './globals.css';

export const metadata: Metadata = {
  title: 'BANCA — Administração',
  description: 'Portal de operação da plataforma BANCA',
  robots: { index: false, follow: false },
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="pt-PT">
      <body className="font-sans antialiased">{children}</body>
    </html>
  );
}
