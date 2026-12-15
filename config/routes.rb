# frozen_string_literal: true

Bancard::Engine.routes.draw do
  resources :confirmations, only: :create
end
