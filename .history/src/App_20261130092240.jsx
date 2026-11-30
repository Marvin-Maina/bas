import { BrowserRouter, Routes, Route} from 'react-router-dom'
import { QueryClient, QueryClientProvider} from '@tanstack/react-query'
import { AuthProvider} from './context/AuthContext'
import ProtectedRoute from './components/ProtectedRoute'
import Search from './pages/Search'
import Login from './pages/Login'
import Sales from './pages/Sales'

const queryClient = new QueryClient()

export default function App() {
  return (
    <QueryClientProvider client={queryClient}></QueryClientProvider>
      <AuthProvider>
        <BrowserRouter>
          <Routes>
            <Route path="/" element={<Search />} />
            <Route path="/login" element={<Login />} />
            <Route path="/sales" element={
              <ProtectedRoute roles={['clerk','manager']}><Sales /></ProtectedRoute>
            } />
          </Routes>
        </BrowserRouter>
      </AuthProvider>
    </QueryClientProvider>
  )
} 