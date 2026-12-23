"use client";

/**
 * The BANCA mark: a market stall, matching the app icon.
 *
 * `animate` unfurls the canopy, pops the goods onto the counter and then lets
 * the canopy breathe, so a dashboard waiting on data still looks alive.
 * The breathing is dropped under prefers-reduced-motion.
 */
export default function BancaLogo({
  size = 40,
  animate = false,
  className = "",
}: {
  size?: number;
  animate?: boolean;
  className?: string;
}) {
  const uid = `bl${size}${animate ? "a" : "s"}`;

  return (
    <>
      <svg
        width={size}
        height={size}
        viewBox="0 0 512 512"
        className={className}
        aria-hidden="true"
        role="presentation"
      >
        <defs>
          <linearGradient id={`${uid}-awning`} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0" stopColor="#FDE047" />
            <stop offset="1" stopColor="#F7B916" />
          </linearGradient>
        </defs>

        <g fill="#FFFFFF" opacity="0.55">
          <rect x="128" y="150" width="18" height="235" rx="9" />
          <rect x="366" y="150" width="18" height="235" rx="9" />
        </g>

        <path
          className={animate ? `${uid}-canopy` : undefined}
          fill={`url(#${uid}-awning)`}
          d="M 100 122 L 412 122 L 412 212
             A 52 52 0 0 1 308 212
             A 52 52 0 0 1 204 212
             A 52 52 0 0 1 100 212 Z"
        />

        <rect x="96" y="340" width="320" height="34" rx="17" fill="#FFFFFF" />

        <circle className={animate ? `${uid}-g1` : undefined} cx="190" cy="316" r="26" fill="#FFFFFF" opacity="0.9" />
        <circle className={animate ? `${uid}-g2` : undefined} cx="256" cy="308" r="34" fill="#FDE047" />
        <circle className={animate ? `${uid}-g3` : undefined} cx="324" cy="316" r="26" fill="#FFFFFF" opacity="0.9" />
      </svg>

      {animate && (
        <style>{`
          .${uid}-canopy {
            transform-origin: 256px 122px;
            animation: ${uid}-drop .7s cubic-bezier(.2,.9,.3,1.2) both,
                       ${uid}-breathe 3.2s ease-in-out 1s infinite;
          }
          @keyframes ${uid}-drop {
            from { transform: scaleY(.2); opacity: 0; }
            to   { transform: scaleY(1);  opacity: 1; }
          }
          @keyframes ${uid}-breathe {
            0%, 100% { transform: scaleY(1); }
            50%      { transform: scaleY(1.04); }
          }
          .${uid}-g1, .${uid}-g2, .${uid}-g3 {
            transform-origin: center;
            animation: ${uid}-pop .45s cubic-bezier(.2,.9,.3,1.4) both;
          }
          .${uid}-g1 { animation-delay: .50s; }
          .${uid}-g2 { animation-delay: .64s; }
          .${uid}-g3 { animation-delay: .78s; }
          @keyframes ${uid}-pop {
            from { opacity: 0; transform: scale(.4); }
            to   { opacity: 1; transform: scale(1); }
          }
          @media (prefers-reduced-motion: reduce) {
            .${uid}-canopy, .${uid}-g1, .${uid}-g2, .${uid}-g3 {
              animation: none;
              opacity: 1;
              transform: none;
            }
          }
        `}</style>
      )}
    </>
  );
}

/** The mark inside its rounded navy tile, as the launcher icon shows it. */
export function BancaLogoTile({
  size = 40,
  animate = false,
}: {
  size?: number;
  animate?: boolean;
}) {
  return (
    <div
      className="flex items-center justify-center shrink-0"
      style={{
        width: size,
        height: size,
        borderRadius: size * 0.223,
        background: "linear-gradient(135deg, #0A62CC 0%, #001F3F 100%)",
      }}
    >
      <BancaLogo size={size * 0.82} animate={animate} />
    </div>
  );
}
