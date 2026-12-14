import { Link } from 'react-router-dom'
import { ChevronRight } from 'lucide-react'
import ForestScene from './ForestScene'

export default function PageHeader({ title, subtitle, breadcrumb = [] }) {
  return (
    <section className="relative overflow-hidden bg-gradient-to-b from-[#d5efe3] to-sun-soft">
      <div className="absolute bottom-44 right-8 h-14 w-14 sm:bottom-auto sm:right-[10%] sm:top-12 sm:h-24 sm:w-24 rounded-full bg-sun shadow-[0_0_0_16px_rgba(255,201,77,0.2)]" aria-hidden="true" />
      <div className="relative z-10 mx-auto max-w-6xl px-5 pb-60 pt-14 sm:pb-44 sm:px-8 lg:pb-56 lg:pt-20">
        {breadcrumb.length > 0 && (
          <nav aria-label="Breadcrumb" className="mb-5">
            <ol className="flex flex-wrap items-center gap-1 text-sm font-semibold text-forest-dark">
              {breadcrumb.map((crumb, index) => (
                <li key={crumb.label} className="flex items-center gap-1">
                  {index > 0 && <ChevronRight className="h-4 w-4" aria-hidden="true" />}
                  {crumb.path ? (
                    <Link to={crumb.path} className="underline-offset-4 hover:underline">{crumb.label}</Link>
                  ) : (
                    <span>{crumb.label}</span>
                  )}
                </li>
              ))}
            </ol>
          </nav>
        )}
        <h1 className="max-w-3xl text-4xl font-black leading-[1.08] text-forest-dark sm:text-5xl lg:text-6xl">{title}</h1>
        {subtitle && <p className="mt-4 max-w-xl text-xl text-[#2c4639]">{subtitle}</p>}
      </div>
      <ForestScene compact className="absolute inset-x-0 bottom-0 h-36 w-full lg:h-44" />
    </section>
  )
}
