export default function Phone({ src, alt, className = '', eager = false }) {
  return (
    <div className={`rounded-[2.4rem] bg-[#12241b] p-2 shadow-[0_24px_60px_-18px_rgba(15,70,48,0.55)] ${className}`}>
      <img
        src={src}
        alt={alt}
        width="640"
        height="1385"
        loading={eager ? 'eager' : 'lazy'}
        decoding="async"
        className="block h-auto w-full rounded-[1.9rem]"
      />
    </div>
  )
}
