class Api::V1::Accounts::Crm::BaseController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization?

  private

  def check_admin_authorization?
    raise Pundit::NotAuthorizedError unless Current.account_user.administrator?
  end

  def set_current_page
    @current_page = params[:page] || 1
  end

  def crm_params_with_account
    permitted_params.merge(account: Current.account)
  end
end
