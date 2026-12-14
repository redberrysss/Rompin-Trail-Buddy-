import { Link } from 'react-router-dom'
import { ArrowRight, ChevronDown, Download } from 'lucide-react'
import umkLogo from '../assets/umk.png'
import jpnpLogo from '../assets/jpnp.png'
import homeScreen from '../assets/app/home.webp'
import exploreScreen from '../assets/app/explore.webp'
import activitiesScreen from '../assets/app/activities.webp'
import captureScreen from '../assets/app/capture.webp'
import facilitatorScreen from '../assets/app/facilitator.webp'
import ForestScene from '../components/ForestScene'
import Phone from '../components/Phone'

const trail = [
  { emoji: '🌳', name: 'Jelajah Hutan', english: 'Nature walk', text: 'Walk the trail, look closely and photograph what you find.', tone: 'bg-[#e3f3e8]' },
  { emoji: '🌿', name: 'Aktiviti Sensori', english: 'Sensory stations', text: 'Four gentle stations for noticing the forest with your senses.', tone: 'bg-sky-light' },
  { emoji: '🗺️', name: 'Treasure Hunt', english: 'Nature treasure hunt', text: 'Search for natural objects from a short picture list.', tone: 'bg-sun-soft' },
  { emoji: '🎨', name: 'Seni Alam', english: 'Nature art', text: 'Turn discoveries into a photo collage or a handmade craft.', tone: 'bg-blossom' },
]

const comforts = [
  ['One thing at a time', 'The home screen shows the next activity first, with a single clear button.'],
  ['The order never changes', 'Activities open in sequence, so children always know what comes next.'],
  ['Skipping is fine', 'A sensory station or a treasure can be skipped without losing progress.'],
  ['Calm to look at', 'Soft forest colours, large buttons and pictures beside the words.'],
]

const faqs = [
  ['Is the app free?', 'Yes. Rompin Forest Explorer is free to download and use.'],
  ['Which phones does it work on?', 'It is made for Android phones and tablets. The Download page lists what your device needs.'],
  ['Does it need internet?', 'You need a connection to log in and to save discoveries. Photo suggestions are worked out on the phone itself.'],
  ['What language is the app in?', 'The app is in Bahasa Melayu, with short sentences and pictures throughout.'],
]

const button = 'inline-flex min-h-13 items-center justify-center gap-2 rounded-2xl px-7 py-3.5 text-lg font-extrabold transition-colors'

export default function Home() {
  return (
    <>
      <section className="relative overflow-hidden bg-gradient-to-b from-[#d5efe3] via-[#eaf3dc] to-sun-soft">
        <div className="absolute right-5 top-[32rem] h-20 w-20 rounded-full bg-sun shadow-[0_0_0_22px_rgba(255,201,77,0.2)] lg:right-[7%] lg:top-16 lg:h-44 lg:w-44" aria-hidden="true" />
        <ForestScene className="absolute inset-x-0 bottom-0 h-64 w-full lg:h-[24rem]" />
        <div className="relative mx-auto grid max-w-6xl items-end gap-12 px-5 pt-14 sm:px-8 lg:grid-cols-[1.15fr_0.85fr] lg:pt-20">
          <div className="lg:self-start lg:pb-72 lg:pt-10">
            <h1 className="text-5xl font-black leading-[1.02] text-forest-dark sm:text-6xl lg:text-7xl">
              The rainforest, one calm step at a time
            </h1>
            <p className="mt-6 max-w-lg text-xl text-[#2c4639]">
              Rompin Forest Explorer guides children with autism through real forest
              activities, with pictures, a camera and a facilitator beside them.
            </p>
            <div className="mt-8 flex flex-wrap gap-3">
              <Link to="/download" className={`${button} bg-forest text-white hover:bg-forest-dark`}>
                <Download className="h-5 w-5" aria-hidden="true" /> Download for Android
              </Link>
              <Link to="/activities" className={`${button} bg-white text-forest-dark hover:bg-cream`}>
                See the activities
              </Link>
            </div>
          </div>
          <div className="mx-auto h-[27rem] w-64 sm:w-72 lg:h-[37rem] lg:w-80">
            <Phone eager src={homeScreen} alt="App home screen greeting Aiman and showing the next activity, Aktiviti Sensori" />
          </div>
        </div>
      </section>

      <section className="bg-cream py-20 lg:py-28">
        <div className="mx-auto max-w-6xl px-5 sm:px-8">
          <h2 className="max-w-2xl text-4xl font-black leading-tight text-forest-dark lg:text-5xl">
            Four activities along one trail
          </h2>
          <p className="mt-4 max-w-xl text-lg text-muted">
            Finishing one opens the next. Complete all four to become a Nature Master.
          </p>
          <ol className="mt-12 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            {trail.map((step) => (
              <li key={step.name} className={`rounded-[1.75rem] p-7 ${step.tone}`}>
                <span className="text-6xl leading-none" aria-hidden="true">{step.emoji}</span>
                <h3 className="mt-6 text-2xl font-black leading-tight text-forest-dark">{step.name}</h3>
                <p className="font-bold text-forest">{step.english}</p>
                <p className="mt-3 text-[#33473c]">{step.text}</p>
              </li>
            ))}
          </ol>
        </div>
      </section>

      <section className="overflow-hidden bg-white py-20 lg:py-28">
        <div className="mx-auto grid max-w-6xl items-center gap-14 px-5 sm:px-8 lg:grid-cols-2">
          <div className="flex items-start justify-center gap-4 sm:gap-6">
            <Phone className="w-40 sm:w-60" src={exploreScreen} alt="Explore screen with tree, flower, insect and bird categories" />
            <Phone className="mt-14 w-40 sm:w-60" src={captureScreen} alt="Camera screen for photographing a discovery or choosing one from the gallery" />
          </div>
          <div>
            <h2 className="text-4xl font-black leading-tight text-forest-dark lg:text-5xl">
              See something? Take its picture.
            </h2>
            <p className="mt-5 text-lg text-muted">
              The app suggests whether a photo shows a tree, flower, insect or bird. The
              child or facilitator checks the answer and can correct it before saving.
            </p>
            <p className="mt-4 text-lg text-muted">
              Suggestions are made on the phone. A photo is uploaded to the child&apos;s
              account only when they choose to save it.
            </p>
            <p className="mt-6 rounded-2xl bg-sun-soft px-5 py-4 font-bold text-[#5c4300]">
              It does not identify species, or tell you whether a plant is safe to touch or eat.
            </p>
          </div>
        </div>
      </section>

      <section className="bg-forest-dark py-20 text-white lg:py-28">
        <div className="mx-auto grid max-w-6xl gap-12 px-5 sm:px-8 lg:grid-cols-[0.9fr_1.1fr]">
          <h2 className="text-4xl font-black leading-tight lg:text-5xl">
            Made to feel predictable, not overwhelming
          </h2>
          <dl className="divide-y divide-white/20">
            {comforts.map(([title, text]) => (
              <div key={title} className="py-6 first:pt-0 last:pb-0">
                <dt className="text-2xl font-extrabold text-[#ffe29a]">{title}</dt>
                <dd className="mt-1 text-lg text-[#e2f3e9]">{text}</dd>
              </div>
            ))}
          </dl>
        </div>
      </section>

      <section className="overflow-hidden bg-cream py-20 lg:py-28">
        <div className="mx-auto grid max-w-6xl items-center gap-14 px-5 sm:px-8 lg:grid-cols-2">
          <div>
            <h2 className="text-4xl font-black leading-tight text-forest-dark lg:text-5xl">
              Facilitators see how everyone is doing
            </h2>
            <p className="mt-5 text-lg text-muted">
              Create a group, share its code, and follow each participant&apos;s
              activities, photos and artwork from one dashboard with simple reports.
            </p>
            <Link to="/user-guide" className="mt-7 inline-flex items-center gap-2 text-lg font-extrabold text-forest underline decoration-2 underline-offset-8 hover:text-forest-dark">
              Read the user guide <ArrowRight className="h-5 w-5" aria-hidden="true" />
            </Link>
          </div>
          <div className="flex items-start justify-center gap-4 sm:gap-6">
            <Phone className="mt-14 w-40 sm:w-60" src={facilitatorScreen} alt="Facilitator dashboard with group code and participant totals" />
            <Phone className="w-40 sm:w-60" src={activitiesScreen} alt="Activities screen showing one finished, one in progress and two locked activities" />
          </div>
        </div>
      </section>

      <section className="bg-white py-16">
        <div className="mx-auto flex max-w-6xl flex-col items-center gap-10 px-5 sm:px-8 md:flex-row md:justify-between">
          <h2 className="max-w-xs text-center text-2xl font-black text-forest-dark md:text-left">
            Trusted by leading organisations
          </h2>
          <div className="flex flex-wrap justify-center gap-12">
            {[[umkLogo, 'Universiti Malaysia Kelantan'], [jpnpLogo, 'Jabatan Perhutanan Negeri Pahang']].map(([logo, name]) => (
              <figure key={name} className="w-44 text-center">
                <img src={logo} alt="" loading="lazy" className="mx-auto h-24 w-auto object-contain" />
                <figcaption className="mt-3 text-sm font-bold text-muted">{name}</figcaption>
              </figure>
            ))}
          </div>
        </div>
      </section>

      <section className="bg-cream py-20 lg:py-28">
        <div className="mx-auto max-w-3xl px-5 sm:px-8">
          <h2 className="text-4xl font-black text-forest-dark">Common questions</h2>
          <div className="mt-8 divide-y-2 divide-cream-dark border-y-2 border-cream-dark">
            {faqs.map(([q, a]) => (
              <details key={q} className="group">
                <summary className="flex cursor-pointer list-none items-center justify-between gap-4 py-5 text-xl font-extrabold text-forest-dark [&::-webkit-details-marker]:hidden">
                  {q}
                  <ChevronDown className="h-6 w-6 shrink-0 transition-transform group-open:rotate-180" aria-hidden="true" />
                </summary>
                <p className="pb-6 pr-10 text-lg text-muted">{a}</p>
              </details>
            ))}
          </div>
        </div>
      </section>

      <section className="relative overflow-hidden bg-forest pb-56 pt-20 text-center text-white lg:pt-28">
        <div className="relative z-10 mx-auto max-w-2xl px-5">
          <h2 className="text-4xl font-black leading-tight lg:text-5xl">Ready for the first walk?</h2>
          <p className="mt-4 text-xl text-[#e2f3e9]">Free for families, schools and nature programmes.</p>
          <Link to="/download" className={`${button} mt-8 bg-sun text-forest-dark hover:bg-[#ffe29a]`}>
            <Download className="h-5 w-5" aria-hidden="true" /> Download for Android
          </Link>
        </div>
        <ForestScene variant="deep" className="absolute inset-x-0 bottom-0 h-56 w-full" />
      </section>
    </>
  )
}
