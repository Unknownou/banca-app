/** The BANCA app icon. `animate` pops it in and floats it gently. */
export default function BancaLogo({
  size = 40,
  animate = false,
}: {
  size?: number;
  animate?: boolean;
}) {
  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img
      src="/banca-logo.png"
      alt="BANCA"
      width={size}
      height={size}
      className={animate ? "banca-logo shrink-0" : "shrink-0"}
    />
  );
}

export const BancaLogoTile = BancaLogo;
