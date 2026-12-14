// Decorative rainforest drawn to match the Android app. Purely visual.
const day = { far: '#a9d8be', mid: '#5fae86', near: '#2b7a55', ground: '#1f6f4a' }
const deep = { far: '#237a56', mid: '#18603f', near: '#0f4630', ground: '#0f4630' }

function Pine({ x, y, h, fill }) {
  return (
    <g fill={fill}>
      <rect x={x - h * 0.04} y={y - h * 0.2} width={h * 0.08} height={h * 0.3} />
      {[0, 1, 2].map((i) => {
        const top = y - h + i * h * 0.23
        const half = h * (0.17 + i * 0.06)
        return <path key={i} d={`M${x} ${top}L${x + half} ${top + h * 0.4}H${x - half}Z`} />
      })}
    </g>
  )
}

function Round({ x, y, h, fill }) {
  return (
    <g fill={fill}>
      <rect x={x - h * 0.04} y={y - h * 0.5} width={h * 0.08} height={h * 0.6} />
      <circle cx={x} cy={y - h * 0.72} r={h * 0.28} />
      <circle cx={x - h * 0.2} cy={y - h * 0.52} r={h * 0.21} />
      <circle cx={x + h * 0.2} cy={y - h * 0.52} r={h * 0.21} />
    </g>
  )
}

export default function ForestScene({ variant = 'day', compact = false, className = '' }) {
  const c = variant === 'day' ? day : deep
  const scene = (
    <>
      <path fill={c.far} d="M0 235C260 170 520 260 800 215S1340 175 1600 225V420H0Z" />
      {[[90, 225, 120], [330, 225, 95], [610, 235, 130], [905, 215, 105], [1180, 205, 125], [1440, 210, 100]].map(
        ([x, y, h]) => <Pine key={x} x={x} y={y} h={h} fill={c.far} />
      )}
      <path fill={c.mid} d="M0 290C300 340 560 250 860 300S1380 335 1600 275V420H0Z" />
      {[[200, 315, 165], [480, 290, 120], [760, 290, 145], [1060, 320, 130], [1330, 315, 175], [1540, 295, 130]].map(
        ([x, y, h]) => <Round key={x} x={x} y={y} h={h} fill={c.mid} />
      )}
      <path fill={c.near} d="M0 365C340 320 640 395 960 360S1420 335 1600 370V420H0Z" />
      {[[40, 385, 200], [360, 365, 120], [660, 385, 105], [1210, 365, 140], [1470, 375, 190]].map(
        ([x, y, h]) => <Pine key={x} x={x} y={y} h={h} fill={c.near} />
      )}
    </>
  )
  return (
    <svg
      viewBox={compact ? '0 0 3200 420' : '0 0 1600 420'}
      preserveAspectRatio="xMidYMax slice"
      className={`overflow-visible ${className}`}
      aria-hidden="true"
      focusable="false"
    >
      {scene}
      {/* Mirrored copy keeps the hills joined up on wide, short headers. */}
      {compact && <g transform="translate(3200 0) scale(-1 1)">{scene}</g>}
    </svg>
  )
}
