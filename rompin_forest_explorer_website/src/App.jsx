import { lazy, Suspense } from 'react'
import { MotionConfig } from 'framer-motion'
import { Routes, Route } from 'react-router-dom'
import Navbar from './components/Navbar'
import Footer from './components/Footer'
import ScrollToTop from './components/ScrollToTop'
import BackToTopButton from './components/BackToTopButton'
import Home from './pages/Home'

const About = lazy(() => import('./pages/About'))
const Features = lazy(() => import('./pages/Features'))
const Activities = lazy(() => import('./pages/Activities'))
const Download = lazy(() => import('./pages/Download'))
const UserGuide = lazy(() => import('./pages/UserGuide'))
const Support = lazy(() => import('./pages/Support'))
const Privacy = lazy(() => import('./pages/Privacy'))
const Terms = lazy(() => import('./pages/Terms'))
const Contact = lazy(() => import('./pages/Contact'))

export default function App() {
  return (
    <MotionConfig reducedMotion="user">
    <div className="min-h-screen flex flex-col bg-cream">
      <ScrollToTop />
      <Navbar />
      <main className="flex-1">
        <Suspense fallback={<div className="min-h-screen" />}>
        <Routes>
          <Route path="/" element={<Home />} />
          <Route path="/about" element={<About />} />
          <Route path="/features" element={<Features />} />
          <Route path="/activities" element={<Activities />} />
          <Route path="/download" element={<Download />} />
          <Route path="/user-guide" element={<UserGuide />} />
          <Route path="/support" element={<Support />} />
          <Route path="/privacy" element={<Privacy />} />
          <Route path="/terms" element={<Terms />} />
          <Route path="/contact" element={<Contact />} />
        </Routes>
        </Suspense>
      </main>
      <Footer />
      <BackToTopButton />
    </div>
    </MotionConfig>
  )
}
