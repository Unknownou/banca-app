import type { DocumentLink } from '@/data/applications';

/**
 * Um documento de KYC.
 *
 * Grande o suficiente para se ler um BI, e com ligação para abrir em tamanho
 * real. Quando não há ficheiro, diz-se porquê — nunca se mostra uma moldura
 * vazia que pareça uma avaria.
 */
export function DocumentCard({
  label,
  link,
}: {
  label: string;
  link: DocumentLink;
}) {
  return (
    <figure className="overflow-hidden rounded-lg border border-banca-border">
      <figcaption className="border-b border-banca-border bg-banca-bg px-3 py-2 text-xs font-semibold uppercase tracking-wide text-banca-muted">
        {label}
      </figcaption>

      {link.kind === 'signed' ? (
        <a href={link.url} target="_blank" rel="noreferrer" className="block">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={link.url}
            alt={label}
            className="h-56 w-full bg-white object-contain"
          />
        </a>
      ) : (
        <div className="flex h-56 items-center justify-center bg-white px-4 text-center">
          <p className="text-sm text-banca-hint">
            {link.kind === 'placeholder'
              ? 'Valor de demonstração — não há ficheiro carregado.'
              : link.kind === 'missing'
                ? 'Não submetido.'
                : `Não foi possível abrir: ${link.message}`}
          </p>
        </div>
      )}
    </figure>
  );
}
