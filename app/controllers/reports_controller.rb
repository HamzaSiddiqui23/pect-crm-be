# frozen_string_literal: true

class ReportsController < ApplicationController
  before_action :authenticate_user!
  rescue_from StandardError, with: :handle_error

  # GET /reports/customer_accounts
  def customer_accounts
    accounts = Account.where(status: :customer).includes(:owner, :opportunities)
    
    # Filters
    accounts = apply_date_filter(accounts, params[:start_date], params[:end_date])
    accounts = accounts.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    render json: {
      data: accounts.map { |account| account_report_json(account) },
      total_count: accounts.count
    }
  end

  # GET /reports/accounts_with_opportunities
  # Query param: days (default: 30)
  def accounts_with_opportunities
    days = params[:days].to_i
    days = 30 if days < 1
    
    # First, get distinct account IDs that have opportunities in the date range
    account_ids_query = Account.joins(:opportunities)
                               .where(opportunities: { created_at: days.days.ago.. })
                               .select('DISTINCT accounts.id')
    
    # Apply date filter on opportunities.created_at (already joined)
    if params[:start_date].present? || params[:end_date].present?
      start_date = params[:start_date].present? ? Date.parse(params[:start_date]) : days.days.ago.to_date
      end_date = params[:end_date].present? ? Date.parse(params[:end_date]) : Date.today
      account_ids_query = account_ids_query.where('opportunities.created_at >= ? AND opportunities.created_at <= ?', 
                                                   start_date.beginning_of_day, end_date.end_of_day)
    end
    
    # Get the account IDs
    account_ids = account_ids_query.pluck(:id)
    
    # Now load the accounts with their associations
    accounts = Account.where(id: account_ids)
                     .includes(:owner, :opportunities)
    
    # Apply owner filter if present
    accounts = accounts.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    render json: {
      data: accounts.map { |account| account_report_json(account) },
      total_count: accounts.count,
      days: days
    }
  end

  # GET /reports/open_opportunities_closing_soon
  def open_opportunities_closing_soon
    opportunities = Opportunity.open
                               .where(close_date: Date.today..30.days.from_now)
                               .includes(:account, :owner, :main_contact)
    
    # Filters
    opportunities = apply_date_filter(opportunities, params[:start_date], params[:end_date], 'opportunities.close_date')
    opportunities = opportunities.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    render json: {
      data: opportunities.map { |opp| opportunity_report_json(opp) },
      total_count: opportunities.count,
      total_value: opportunities.sum(:estimated_value) || 0
    }
  end

  # GET /reports/closed_won_opportunities
  def closed_won_opportunities
    opportunities = Opportunity.where(stage: :closed_won)
                               .includes(:account, :owner, :main_contact)
    
    # Filters
    opportunities = apply_date_filter(opportunities, params[:start_date], params[:end_date], 'opportunities.updated_at')
    opportunities = opportunities.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    render json: {
      data: opportunities.map { |opp| opportunity_report_json(opp) },
      total_count: opportunities.count,
      total_value: opportunities.sum(:estimated_value) || 0
    }
  end

  # GET /reports/deal_pipeline
  def deal_pipeline
    opportunities = Opportunity.open.includes(:account, :owner, :main_contact)
    
    # Filters
    opportunities = apply_date_filter(opportunities, params[:start_date], params[:end_date], 'opportunities.created_at')
    opportunities = opportunities.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    # Group by stage
    pipeline_data = Opportunity.stages.keys.map do |stage|
      stage_opps = opportunities.select { |opp| opp.stage == stage }
      {
        stage: stage,
        count: stage_opps.count,
        total_value: stage_opps.sum(&:estimated_value) || 0,
        opportunities: stage_opps.map { |opp| opportunity_report_json(opp) }
      }
    end
    
    render json: {
      data: pipeline_data,
      total_count: opportunities.count,
      total_value: opportunities.sum(&:estimated_value) || 0
    }
  end

  # GET /reports/overdue_opportunities
  def overdue_opportunities
    opportunities = Opportunity.open
                               .where('opportunities.close_date IS NOT NULL AND opportunities.close_date < ?', Date.today)
                               .includes(:account, :owner, :main_contact)
    
    # Filters
    opportunities = apply_date_filter(opportunities, params[:start_date], params[:end_date], 'opportunities.close_date')
    opportunities = opportunities.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    render json: {
      data: opportunities.map { |opp| opportunity_report_json(opp) },
      total_count: opportunities.count,
      total_value: opportunities.sum(:estimated_value) || 0
    }
  end

  # GET /reports/open_opportunities_no_activity
  def open_opportunities_no_activity
    days = params[:days].to_i
    days = 15 if days < 1
    
    cutoff_date = days.days.ago
    
    # Find opportunities with recent activities
    recent_activity_opportunity_ids = Activity.where('occurred_at >= ?', cutoff_date)
                                               .where.not(opportunity_id: nil)
                                               .pluck(:opportunity_id)
                                               .uniq
    
    # Find open opportunities with no recent activity
    opportunities = Opportunity.open
                               .where(
                                 '(opportunities.last_contacted_at IS NULL OR opportunities.last_contacted_at < ?) AND (opportunities.id NOT IN (?))',
                                 cutoff_date,
                                 recent_activity_opportunity_ids.present? ? recent_activity_opportunity_ids : [0]
                               )
                               .includes(:account, :owner, :main_contact)
    
    # Additional filters
    opportunities = apply_date_filter(opportunities, params[:start_date], params[:end_date], 'opportunities.created_at')
    opportunities = opportunities.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    
    render json: {
      data: opportunities.map { |opp| opportunity_report_json(opp) },
      total_count: opportunities.count,
      total_value: opportunities.sum(:estimated_value) || 0,
      days: days
    }
  end

  # GET /reports/leads_no_activity
  def leads_no_activity
    days = params[:days].to_i
    days = 5 if days < 1

    cutoff_date = days.days.ago

    # Find lead IDs with recent activities
    recent_activity_lead_ids = Activity.where('occurred_at >= ?', cutoff_date)
                                       .where(activityable_type: 'Lead')
                                       .pluck(:activityable_id)
                                       .uniq

    # Find unconverted leads with no recent activity
    leads = Lead.unconverted
                .where.not(id: recent_activity_lead_ids)
                .includes(:owner, :created_by)

    # Additional filters
    leads = apply_date_filter(leads, params[:start_date], params[:end_date], 'leads.created_at')
    leads = leads.where(owner_id: params[:owner_id]) if params[:owner_id].present?

    render json: {
      data: leads.order(updated_at: :asc).map { |lead| lead_report_json(lead) },
      total_count: leads.count,
      days: days
    }
  end

  # GET /reports/leads_without_owner
  def leads_without_owner
    leads = Lead.unconverted.where(owner_id: nil).includes(:created_by)

    # Filters
    leads = apply_date_filter(leads, params[:start_date], params[:end_date], 'leads.created_at')

    render json: {
      data: leads.order(created_at: :desc).map { |lead| lead_report_json(lead) },
      total_count: leads.count
    }
  end

  # GET /reports/leads_by_status
  def leads_by_status
    leads = Lead.includes(:owner, :created_by)

    # Filters
    leads = apply_date_filter(leads, params[:start_date], params[:end_date], 'leads.created_at')
    leads = leads.where(owner_id: params[:owner_id]) if params[:owner_id].present?

    # Group by status
    status_data = Lead.statuses.keys.map do |status|
      status_leads = leads.select { |l| l.status == status }
      {
        status: status,
        label: status.titleize,
        count: status_leads.count,
        total_potential_value: status_leads.sum { |l| l.potential_project_value || 0 },
        leads: status_leads.map { |lead| lead_report_json(lead) }
      }
    end

    render json: {
      data: status_data,
      total_count: leads.count,
      total_potential_value: leads.sum { |l| l.potential_project_value || 0 }
    }
  end

  # GET /reports/leads_by_source
  def leads_by_source
    leads = Lead.includes(:owner, :created_by)

    # Filters
    leads = apply_date_filter(leads, params[:start_date], params[:end_date], 'leads.created_at')
    leads = leads.where(owner_id: params[:owner_id]) if params[:owner_id].present?

    # Group by source
    sources = leads.map(&:source).compact.uniq.sort
    sources << nil if leads.any? { |l| l.source.blank? }

    source_data = sources.map do |source|
      source_leads = source.nil? ? leads.select { |l| l.source.blank? } : leads.select { |l| l.source == source }
      {
        source: source || 'Unknown',
        count: source_leads.count,
        total_potential_value: source_leads.sum { |l| l.potential_project_value || 0 },
        leads: source_leads.map { |lead| lead_report_json(lead) }
      }
    end

    render json: {
      data: source_data.sort_by { |d| -d[:count] },
      total_count: leads.count
    }
  end

  # GET /reports/leads_converted
  def leads_converted
    # Get converted leads
    converted_leads = Lead.converted.includes(:owner, :created_by, :converted_to_account)

    # Filters
    converted_leads = apply_date_filter(converted_leads, params[:start_date], params[:end_date], 'leads.converted_at')
    converted_leads = converted_leads.where(owner_id: params[:owner_id]) if params[:owner_id].present?

    total_leads = Lead.count
    converted_count = converted_leads.count
    conversion_rate = total_leads > 0 ? (converted_count.to_f / total_leads * 100).round(1) : 0

    render json: {
      data: converted_leads.order(converted_at: :desc).map { |lead| lead_report_json(lead) },
      total_count: converted_count,
      total_leads: total_leads,
      conversion_rate: conversion_rate
    }
  end

  # GET /reports/dashboard_stats
  def dashboard_stats
    # Date filters
    start_date = params[:start_date].present? ? Date.parse(params[:start_date]) : nil
    end_date = params[:end_date].present? ? Date.parse(params[:end_date]) : nil
    
    # Owner filter
    owner_filter = params[:owner_id].present? ? { owner_id: params[:owner_id] } : {}
    
    # Customer accounts count
    customer_accounts = Account.where(status: :customer)
    customer_accounts = customer_accounts.where(owner_filter) if owner_filter.present?
    customer_accounts = apply_date_filter(customer_accounts, start_date, end_date) if start_date || end_date
    
    # Open opportunities
    open_opps = Opportunity.open.where(owner_filter)
    open_opps = apply_date_filter(open_opps, start_date, end_date, 'opportunities.created_at') if start_date || end_date
    
    # Closed won opportunities
    closed_won_opps = Opportunity.where(stage: :closed_won).where(owner_filter)
    closed_won_opps = apply_date_filter(closed_won_opps, start_date, end_date, 'opportunities.updated_at') if start_date || end_date
    
    # Opportunities closing in next 30 days
    closing_soon = Opportunity.open
                               .where(close_date: Date.today..30.days.from_now)
                               .where(owner_filter)
    closing_soon = apply_date_filter(closing_soon, start_date, end_date, 'opportunities.close_date') if start_date || end_date
    
    # Opportunities with no activity
    no_activity_cutoff = 15.days.ago
    no_activity_opps = Opportunity.open
                                   .where(owner_filter)
                                   .where(
                                     'opportunities.last_contacted_at IS NULL OR opportunities.last_contacted_at < ?',
                                     no_activity_cutoff
                                   )
    
    # Pipeline by stage
    pipeline_by_stage = Opportunity.stages.keys.map do |stage|
      stage_opps = Opportunity.where(stage: stage).where(owner_filter)
      stage_opps = apply_date_filter(stage_opps, start_date, end_date, 'opportunities.created_at') if start_date || end_date
      {
        stage: stage,
        count: stage_opps.count,
        total_value: stage_opps.sum(:estimated_value) || 0
      }
    end
    
    # Lead stats
    all_leads = Lead.all
    all_leads = all_leads.where(owner_id: params[:owner_id]) if params[:owner_id].present?
    unconverted_leads = Lead.unconverted
    unconverted_leads = unconverted_leads.where(owner_id: params[:owner_id]) if params[:owner_id].present?

    # Leads with no activity in last 5 days
    lead_no_activity_cutoff = 5.days.ago
    recent_lead_activity_ids = Activity.where('occurred_at >= ?', lead_no_activity_cutoff)
                                        .where(activityable_type: 'Lead')
                                        .pluck(:activityable_id)
                                        .uniq
    leads_no_activity = unconverted_leads.where.not(id: recent_lead_activity_ids)

    # Leads without owner
    leads_without_owner = Lead.unconverted.where(owner_id: nil)

    # Leads by status
    leads_by_status = Lead.statuses.keys.map do |status|
      status_leads = all_leads.where(status: status)
      status_leads = apply_date_filter(status_leads, start_date, end_date, 'leads.created_at') if start_date || end_date
      {
        status: status,
        label: status.titleize,
        count: status_leads.count
      }
    end

    render json: {
      customer_accounts_count: customer_accounts.count,
      open_opportunities_count: open_opps.count,
      open_opportunities_value: open_opps.sum(:estimated_value) || 0,
      closed_won_count: closed_won_opps.count,
      closed_won_value: closed_won_opps.sum(:estimated_value) || 0,
      closing_soon_count: closing_soon.count,
      closing_soon_value: closing_soon.sum(:estimated_value) || 0,
      no_activity_count: no_activity_opps.count,
      no_activity_value: no_activity_opps.sum(:estimated_value) || 0,
      pipeline_by_stage: pipeline_by_stage,
      total_leads_count: all_leads.count,
      unconverted_leads_count: unconverted_leads.count,
      leads_no_activity_count: leads_no_activity.count,
      leads_without_owner_count: leads_without_owner.count,
      leads_converted_count: Lead.converted.count,
      leads_by_status: leads_by_status
    }
  end

  private

  def handle_error(exception)
    Rails.logger.error "ReportsController Error: #{exception.class} - #{exception.message}"
    Rails.logger.error exception.backtrace.join("\n")
    
    render json: {
      error: 'An error occurred while generating the report',
      message: Rails.env.development? ? exception.message : 'Please try again or contact support'
    }, status: :internal_server_error
  end

  def apply_date_filter(relation, start_date, end_date, date_column = 'created_at')
    return relation unless start_date || end_date

    begin
      start_date = start_date.is_a?(String) ? Date.parse(start_date) : start_date if start_date
      end_date = end_date.is_a?(String) ? Date.parse(end_date) : end_date if end_date
    rescue ArgumentError => e
      Rails.logger.error "Invalid date format: #{e.message}"
      return relation
    end
    
    start_date ||= Date.new(1900, 1, 1)
    end_date ||= Date.today
    
    relation.where("#{date_column} >= ? AND #{date_column} <= ?", start_date.beginning_of_day, end_date.end_of_day)
  end

  def account_report_json(account)
    {
      id: account.id,
      name: account.name,
      status: account.status,
      email: account.email,
      phone: account.phone,
      industry: account.industry,
      owner_id: account.owner_id,
      owner: account.owner ? {
        id: account.owner.id,
        name: account.owner.name,
        email: account.owner.email
      } : nil,
      opportunities_count: account.opportunities.count,
      created_at: account.created_at,
      updated_at: account.updated_at
    }
  end

  def lead_report_json(lead)
    {
      id: lead.id,
      first_name: lead.first_name,
      last_name: lead.last_name,
      company_name: lead.company_name,
      email: lead.email,
      phone: lead.phone,
      status: lead.status,
      source: lead.source,
      industry: lead.industry,
      potential_project_value: lead.potential_project_value,
      potential_projects: lead.potential_projects,
      owner_id: lead.owner_id,
      owner: lead.owner ? {
        id: lead.owner.id,
        name: lead.owner.name,
        email: lead.owner.email
      } : nil,
      created_by: lead.created_by ? {
        id: lead.created_by.id,
        name: lead.created_by.name
      } : nil,
      converted_at: lead.converted_at,
      converted_to_account_id: lead.converted_to_account_id,
      created_at: lead.created_at,
      updated_at: lead.updated_at
    }
  end

  def opportunity_report_json(opportunity)
    {
      id: opportunity.id,
      name: opportunity.name,
      account_id: opportunity.account_id,
      account: opportunity.account ? {
        id: opportunity.account.id,
        name: opportunity.account.name
      } : nil,
      stage: opportunity.stage,
      estimated_value: opportunity.estimated_value,
      probability: opportunity.probability,
      close_date: opportunity.close_date,
      owner_id: opportunity.owner_id,
      owner: opportunity.owner ? {
        id: opportunity.owner.id,
        name: opportunity.owner.name,
        email: opportunity.owner.email
      } : nil,
      last_contacted_at: opportunity.last_contacted_at,
      created_at: opportunity.created_at,
      updated_at: opportunity.updated_at
    }
  end
end
