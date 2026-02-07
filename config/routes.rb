Rails.application.routes.draw do
  mount_devise_token_auth_for 'User', at: 'auth', controllers: {
    sessions: 'overrides/devise_token_auth/sessions',
    registrations: 'overrides/devise_token_auth/registrations'
  }, defaults: { format: :json }
  
  # Active Storage routes are automatically mounted by Rails 8
  # We override the direct uploads controller for authentication
  post '/rails/active_storage/direct_uploads', to: 'active_storage/direct_uploads#create', defaults: { format: :json }
  
  # Users CRUD endpoints (protected)
  resources :users, defaults: { format: :json }, except: [:new, :edit] do
    # File management endpoints
    member do
      post :upload_picture
      delete :remove_picture
    end
  end
  
  # Leads CRUD endpoints (protected)
  resources :leads, defaults: { format: :json }, except: [:new, :edit] do
    member do
      post :convert_to_account
      post :attach_files
      delete 'attachments/:attachment_id', to: 'leads#remove_attachment', as: :remove_attachment
    end
  end
  
  # Accounts CRUD endpoints (protected)
  resources :accounts, defaults: { format: :json }, except: [:new, :edit] do
    resources :opportunities, defaults: { format: :json }, except: [:new, :edit]
    
    # File management endpoints
    member do
      post :attach_files
      delete 'attachments/:attachment_id', to: 'accounts#remove_attachment', as: :remove_attachment
      post :upload_logo
      delete :remove_logo
    end
  end
  
  # Contacts CRUD endpoints (protected)
  resources :contacts, defaults: { format: :json }, except: [:new, :edit]
  
  # Opportunities CRUD endpoints (protected)
  resources :opportunities, defaults: { format: :json }, except: [:new, :edit] do
    # File management endpoints
    member do
      post :attach_files
      delete 'attachments/:attachment_id', to: 'opportunities#remove_attachment', as: :remove_attachment
    end
  end
  
  # Comments CRUD endpoints (protected)
  resources :comments, defaults: { format: :json }, except: [:new, :edit]
  
  # Activities CRUD endpoints (protected)
  resources :activities, defaults: { format: :json }, except: [:new, :edit]
  
  # Reports endpoints (protected)
  get 'reports/customer_accounts', to: 'reports#customer_accounts', defaults: { format: :json }
  get 'reports/accounts_with_opportunities', to: 'reports#accounts_with_opportunities', defaults: { format: :json }
  get 'reports/open_opportunities_closing_soon', to: 'reports#open_opportunities_closing_soon', defaults: { format: :json }
  get 'reports/closed_won_opportunities', to: 'reports#closed_won_opportunities', defaults: { format: :json }
  get 'reports/deal_pipeline', to: 'reports#deal_pipeline', defaults: { format: :json }
  get 'reports/open_opportunities_no_activity', to: 'reports#open_opportunities_no_activity', defaults: { format: :json }
  get 'reports/overdue_opportunities', to: 'reports#overdue_opportunities', defaults: { format: :json }
  get 'reports/leads_no_activity', to: 'reports#leads_no_activity', defaults: { format: :json }
  get 'reports/leads_without_owner', to: 'reports#leads_without_owner', defaults: { format: :json }
  get 'reports/leads_by_status', to: 'reports#leads_by_status', defaults: { format: :json }
  get 'reports/leads_by_source', to: 'reports#leads_by_source', defaults: { format: :json }
  get 'reports/leads_converted', to: 'reports#leads_converted', defaults: { format: :json }
  get 'reports/dashboard_stats', to: 'reports#dashboard_stats', defaults: { format: :json }
  
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # AWS SES webhook for inbound emails (SNS notifications)
  post "webhooks/email", to: "email_webhook#receive"

  # Letter Opener Web UI for previewing emails in development
  mount LetterOpenerWeb::Engine, at: "/letter_opener" if Rails.env.development?

  # Defines the root path route ("/")
  # root "posts#index"
end
